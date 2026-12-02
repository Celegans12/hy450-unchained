// Decompile functions grouped by their original source file.
// Input TSV (script arg 1): <srcfile>\t<line>\t<function name>\t<hex address>
// Output dir (script arg 2): one .c per source file, functions in source-line order.
//@category HY450
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.address.*;
import java.io.*;
import java.nio.file.*;
import java.util.*;

public class DecompileByFile extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] a = getScriptArgs();
        Path tsv = Paths.get(a[0]);
        Path out = Paths.get(a[1]);
        Map<String, List<String[]>> byFile = new TreeMap<>();
        for (String l : Files.readAllLines(tsv)) {
            String[] f = l.split("\t");
            if (f.length < 4) continue;
            byFile.computeIfAbsent(f[0], k -> new ArrayList<>()).add(f);
        }
        DecompInterface d = new DecompInterface();
        DecompileOptions opt = new DecompileOptions();
        d.setOptions(opt);
        d.toggleCCode(true);
        d.toggleSyntaxTree(false);
        d.setSimplificationStyle("decompile");
        if (!d.openProgram(currentProgram)) throw new Exception("decompiler: " + d.getLastMessage());
        AddressSpace sp = currentProgram.getAddressFactory().getDefaultAddressSpace();
        Listing lst = currentProgram.getListing();
        // Neutralise ftrace hooks in memory (project is opened -readOnly, nothing is saved):
        // "str lr,[sp,#-4]!" (e52de004) + "bl __gnu_mcount_nc" -> two NOPs (e320f000), so the decompiler does not
        // treat r0-r3/lr as clobbered (removes extraout_/unaff_ noise and restores real arguments).
        int patched = 0;
        for (Function f : currentProgram.getFunctionManager().getFunctions(true)) {
            if (!f.getName().equals("__gnu_mcount_nc")) continue;
            println("check: __gnu_mcount_nc noReturn=" + f.hasNoReturn() + " (must be false)");
            ghidra.program.model.mem.Memory mem = currentProgram.getMemory();
            byte[] nop = {(byte)0x00, (byte)0xf0, (byte)0x20, (byte)0xe3};
            for (ghidra.program.model.symbol.Reference r :
                    currentProgram.getReferenceManager().getReferencesTo(f.getEntryPoint())) {
                if (!r.getReferenceType().isCall()) continue;
                Address call = r.getFromAddress();
                Address push = call.subtract(4);
                if (mem.getInt(push) != 0xe52de004) continue;
                clearListing(push, call.add(3));
                mem.setBytes(push, nop);
                mem.setBytes(call, nop);
                disassemble(push);
                patched++;
            }
        }
        println("check: ftrace hooks neutralised: " + patched);
        int done = 0, fail = 0;
        for (Map.Entry<String, List<String[]>> e : byFile.entrySet()) {
            List<String[]> fs = e.getValue();
            fs.sort(Comparator.comparingInt(x -> Integer.parseInt(x[1])));
            Path p = out.resolve(e.getKey());
            Files.createDirectories(p.getParent());
            try (PrintWriter w = new PrintWriter(Files.newBufferedWriter(p))) {
                w.println("// " + e.getKey() + " - decompiled by Ghidra from the stock HY450 vmlinux (5.4.99 #539, 2025-07-31) with DWARF.");
                w.println("// Function names, parameter names and types are the vendor's own (DWARF); bodies are decompiler output.");
                w.println("// Not compilable as-is: rewrite against the BSP headers. Line numbers = start line in the vendor file.");
                w.println();
                for (String[] f : fs) {
                    if (monitor.isCancelled()) return;
                    Address ad = sp.getAddress(Long.parseLong(f[3].replace("0x", ""), 16));
                    Function fn = lst.getFunctionAt(ad);
                    if (fn == null) fn = createFunction(ad, f[2]);
                    w.println("// ---- line " + f[1] + ": " + f[2] + " @ " + f[3]);
                    if (fn == null) { w.println("// (no function at address)\n"); fail++; continue; }
                    DecompileResults r = d.decompileFunction(fn, 120, monitor);
                    if (r != null && r.decompileCompleted() && r.getDecompiledFunction() != null) {
                        w.println(r.getDecompiledFunction().getC());
                        done++;
                    } else {
                        w.println("// decompile failed: " + (r == null ? "null" : r.getErrorMessage()) + "\n");
                        fail++;
                    }
                }
            }
            println("wrote " + p + " (" + fs.size() + " functions)");
        }
        d.dispose();
        println("DONE ok=" + done + " fail=" + fail);
    }
}
