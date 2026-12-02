#!/bin/bash
cd ~/ota-work/vapps/jadx/MagcubicOS/sources
F=com/htc/magcubicos/activity/ProjectActivity.java
grep -n -E "cur_project_mode|project_name|setProjection|Projection|mirror|setMirror|flip|panelvalue" $F | head -30
L=$(grep -n "void updateProjectMode\|void setProjectMode\|private void .*[Pp]roject.*(" $F | head -3); echo "$L"
grep -rn -E "panelvalue|projective_mode|setPanelValue|SetMirror|setMirror|MirrorMode" --include=*.java . | head -20
