// Pre-script: disable the "Non-Returning Functions - Discovered" analyzer. On this ARM32 kernel every function calls
// __gnu_mcount_nc (ftrace) first; the analyzer marks it non-returning and every function body is cut after it.
//@category HY450
import ghidra.app.script.GhidraScript;
import java.util.Map;

public class NoDiscoveredNoReturn extends GhidraScript {
    @Override
    public void run() throws Exception {
        Map<String, String> opts = getCurrentAnalysisOptionsAndValues(currentProgram);
        for (String k : opts.keySet())
            if (k.toLowerCase().contains("non-returning")) println("option: " + k + " = " + opts.get(k));
        setAnalysisOption(currentProgram, "Non-Returning Functions - Discovered", "false");
        println("disabled: Non-Returning Functions - Discovered");
    }
}
