// Decompile functions at given addresses (Thumb if requested). Args: <outfile> <thumb 0|1> <hexaddr>...
//@category HY450
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.address.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.lang.Register;
import java.io.*;
import java.math.BigInteger;

public class DecompileAt extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] a = getScriptArgs();
        boolean thumb = a[1].equals("1");
        DecompInterface d = new DecompInterface();
        d.setOptions(new DecompileOptions());
        d.openProgram(currentProgram);
        Register tm = currentProgram.getRegister("TMode");
        try (PrintWriter w = new PrintWriter(new FileWriter(a[0]))) {
            for (int i = 2; i < a.length; i++) {
                Address ad = toAddr(Long.parseLong(a[i].replace("0x", ""), 16));
                Function fn = getFunctionAt(ad);
                if (thumb && tm != null && fn == null) {
                    Address end = ad.add(0x800);
                    clearListing(ad, end);
                    currentProgram.getProgramContext().setValue(tm, ad, end, BigInteger.ONE);
                }
                if (fn == null) { disassemble(ad); fn = createFunction(ad, null); }
                w.println("// ===== " + a[i]);
                if (fn == null) { w.println("// no function"); continue; }
                DecompileResults r = d.decompileFunction(fn, 300, monitor);
                w.println(r.decompileCompleted() ? r.getDecompiledFunction().getC() : "// failed: " + r.getErrorMessage());
            }
        }
        d.dispose();
        println("DecompileAt done");
    }
}
