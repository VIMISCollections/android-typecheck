import java.io.*;
import java.util.*;
import java.util.zip.*;

/**
 * Patches hybridroid_types.jar to fix WALA's SSAInvokeInstruction.getUse()
 * which crashes on Jetpack Compose annotation methods with 0 parameters.
 *
 * Fix: When index >= params.length, return -1 instead of throwing
 * ArrayIndexOutOfBoundsException.
 */
public class Patcher {

    public static void main(String[] args) throws Exception {
        if (args.length < 2) {
            System.err.println("Usage: Patcher <input.jar> <output.jar>");
            System.exit(1);
        }
        String inputPath  = args[0];
        String outputPath = args[1];

        ZipFile zipIn = new ZipFile(inputPath);
        FileOutputStream fos = new FileOutputStream(outputPath);
        ZipOutputStream zos = new ZipOutputStream(fos);

        int patched = 0;
        Set<String> seen = new HashSet<String>();

        Enumeration<? extends ZipEntry> entries = zipIn.entries();
        while (entries.hasMoreElements()) {
            ZipEntry entry = entries.nextElement();
            // Skip duplicate entries (common in bundled dependency JARs)
            if (!seen.add(entry.getName())) {
                continue;
            }

            ZipEntry newEntry = new ZipEntry(entry.getName());
            zos.putNextEntry(newEntry);

            InputStream is = zipIn.getInputStream(entry);

            if ("com/ibm/wala/ssa/SSAInvokeInstruction.class".equals(entry.getName())) {
                byte[] classBytes = readAllBytes(is);
                boolean[] didPatch = { false };
                byte[] patchedBytes = patchGetUse(classBytes, didPatch);
                if (didPatch[0]) {
                    patched++;
                    System.out.println("[OK] Patched: " + entry.getName());
                } else {
                    System.out.println("[WARN] Pattern not found in: " + entry.getName());
                }
                zos.write(patchedBytes);
            } else {
                copyStream(is, zos);
            }
            zos.closeEntry();
        }

        zipIn.close();
        zos.finish();
        zos.close();

        System.out.println("Done. Patched " + patched + " class(es). Output: " + outputPath);
    }

    /**
     * Patches the getUse(int) method in SSAInvokeInstruction.class.
     *
     * Original bytecode at method-local offsets 49-106:
     *   49: iload_1
     *   50: aload_0
     *   51: getfield #3 (params:[I)
     *   54: arraylength
     *   55: if_icmplt 107    <- 0xA1 0x00 0x34  (branch = 107-55 = 52 = 0x34)
     *   58-106: throw ArrayIndexOutOfBoundsException  <- 49 bytes
     *
     * Fix: replace offset 58-106 with:
     *   aload_0            (0x2A)    push 'this'
     *   getfield #7        (0xB4 0x00 0x07)  load this.exception (always a valid SSA var > 0)
     *   ireturn            (0xAC)
     *   nop * 44           (0x00)
     *
     * Why this.exception?
     *   - WALA requires getUse() to return a value > 0 (SSA variable numbers start at 1).
     *   - 0 crashes DefaultPointerKeyFactory.getPointerKeyForLocal (checks v <= 0).
     *   - -1 crashes DefUse.getDef(-1) (array index out of bounds).
     *   - this.exception is always allocated as a valid SSA variable > 0 by WALA's IR builder.
     *   - For Compose annotation methods (never actually called), this creates a harmless
     *     dummy constraint that has no effect on analysis correctness.
     *   - Constant pool index #7 = Field exception:I (verified from copyForSSA bytecode).
     */
    static byte[] patchGetUse(byte[] bytes, boolean[] didPatch) {
        // The if_icmplt instruction at method offset 55, target 107, branch = +52 = 0x34
        // Opcode: 0xA1, branch high byte: 0x00, branch low byte: 0x34
        byte[] pattern = { (byte)0xA1, (byte)0x00, (byte)0x34 };

        int found = -1;
        for (int i = 0; i < bytes.length - pattern.length; i++) {
            if (matches(bytes, i, pattern)) {
                found = i;
                System.out.println("  Found if_icmplt @file-offset " + i
                        + " (patching throw block at offset " + (i + 3) + ")");
                break;
            }
        }

        if (found < 0) {
            System.out.println("  Pattern 'if_icmplt +52' not found – class may already be patched or layout changed.");
            return bytes;
        }

        // The throw block is 49 bytes starting at found+3
        int throwStart = found + 3;
        int throwLen   = 49;  // offsets 58..106 inclusive = 49 bytes

        if (throwStart + throwLen > bytes.length) {
            System.out.println("  Not enough bytes after pattern; skipping patch.");
            return bytes;
        }

        // Replace throw block with: aload_0, getfield #7 (exception:I), ireturn, nop*44
        // Returns this.exception — a valid SSA variable > 0 — when index >= params.length.
        bytes[throwStart]     = (byte) 0x2A; // aload_0
        bytes[throwStart + 1] = (byte) 0xB4; // getfield
        bytes[throwStart + 2] = (byte) 0x00; // #7 high byte
        bytes[throwStart + 3] = (byte) 0x07; // #7 low byte  (exception:I)
        bytes[throwStart + 4] = (byte) 0xAC; // ireturn
        for (int j = throwStart + 5; j < throwStart + throwLen; j++) {
            bytes[j] = (byte) 0x00; // nop
        }
        didPatch[0] = true;
        return bytes;
    }

    static boolean matches(byte[] data, int offset, byte[] pattern) {
        for (int i = 0; i < pattern.length; i++) {
            if (data[offset + i] != pattern[i]) return false;
        }
        return true;
    }

    static byte[] readAllBytes(InputStream is) throws IOException {
        ByteArrayOutputStream buf = new ByteArrayOutputStream();
        byte[] tmp = new byte[8192];
        int n;
        while ((n = is.read(tmp)) > 0) {
            buf.write(tmp, 0, n);
        }
        return buf.toByteArray();
    }

    static void copyStream(InputStream in, OutputStream out) throws IOException {
        byte[] buf = new byte[8192];
        int n;
        while ((n = in.read(buf)) > 0) {
            out.write(buf, 0, n);
        }
    }
}
