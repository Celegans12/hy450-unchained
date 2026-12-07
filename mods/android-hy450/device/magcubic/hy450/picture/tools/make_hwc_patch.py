#!/usr/bin/env python3
"""Regenerates mods/android-hy450/patches/0030-drm_hwcomposer-hy450-picture-lut.patch.

Reads the four touched files from a drm_hwcomposer checkout (read only), applies the edits below in a temp git
repo together with picture/hwc/Hy450Picture.{h,cpp}, and writes `git diff` as the patch.

    python3 make_hwc_patch.py ~/aosp17/external/drm_hwcomposer <out.patch>
"""
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
FILES = ["Android.bp", "drm/DrmAtomicStateManager.h", "drm/DrmAtomicStateManager.cpp", "drm/DrmHwc.cpp"]

EDITS = {
    "Android.bp": [(
        '        "drm/DrmAtomicStateManager.cpp",\n',
        '        "drm/DrmAtomicStateManager.cpp",\n'
        '        "hy450/Hy450Picture.cpp",\n',
    )],
    "drm/DrmAtomicStateManager.h": [(
        "  // Cached color pipeline property\n",
        "  // HY450: the picture LUT (hy450/Hy450Picture.h) and the spec it was built from.\n"
        "  std::shared_ptr<DrmModeUserPropertyBlobUnique> hy450_lut_blob_;\n"
        "  std::string hy450_lut_spec_;\n"
        "\n"
        "  // Cached color pipeline property\n",
    )],
    "drm/DrmAtomicStateManager.cpp": [
        ('#include "hwc/HwcWriteback.h"  // IWYU pragma: keep\n',
         '#include "hwc/HwcWriteback.h"  // IWYU pragma: keep\n'
         '#include "hy450/Hy450Picture.h"\n'),
        ("  // If the color pipeline is disabled or tearing down, clear the gamma LUTs.\n"
         "  if (!use_color_pipeline_ || args.teardown) {\n"
         "    return clear_gamma_luts();\n"
         "  }\n",
         "  // If the color pipeline is disabled or tearing down, clear the gamma LUTs.\n"
         "  if (!use_color_pipeline_ || args.teardown) {\n"
         "    // HY450: without the colour pipeline the CRTC's GAMMA_LUT carries the picture controls (gamma level,\n"
         "    // white balance, brightness, contrast) the HY450Picture app keeps in properties, per shown source.\n"
         "    if (!args.teardown && !use_log_gamma && gamma_lut_prop && lut_size) {\n"
         "      const std::string spec = hy450::CurrentSpec();\n"
         "      if (!spec.empty() && (spec != hy450_lut_spec_ || !hy450_lut_blob_)) {\n"
         "        hy450_lut_blob_.reset();\n"
         "        hy450_lut_spec_.clear();\n"
         "        if (auto curve = hy450::ParseCurve(spec)) {\n"
         "          const auto lut = hy450::BuildLut(*curve, lut_size.value());\n"
         "          auto blob = pipe_->device->RegisterUserPropertyBlob(\n"
         "              lut.data(), lut.size() * sizeof(lut[0]));\n"
         "          if (blob) {\n"
         "            hy450_lut_blob_ =\n"
         "                std::make_shared<DrmModeUserPropertyBlobUnique>(std::move(blob));\n"
         "            hy450_lut_spec_ = spec;\n"
         "          } else {\n"
         "            ALOGE(\"hy450 picture: cannot register the gamma blob\");\n"
         "          }\n"
         "        }\n"
         "      }\n"
         "      if (!spec.empty() && hy450_lut_blob_) {\n"
         "        bool ret = gamma_lut_prop.AtomicSet(*request.property_set,\n"
         "                                            GetBlobId(hy450_lut_blob_));\n"
         "        if (log_gamma_lut_prop &&\n"
         "            !log_gamma_lut_prop.AtomicSet(*request.property_set, 0)) {\n"
         "          ret = false;\n"
         "        }\n"
         "        request.used_kms_objects.cached_blobs.emplace_back(hy450_lut_blob_);\n"
         "        return ret;\n"
         "      }\n"
         "    }\n"
         "    return clear_gamma_luts();\n"
         "  }\n"),
    ],
    "drm/DrmHwc.cpp": [
        ('#include "drm/DrmDisplayPipeline.h"\n',
         '#include "drm/DrmDisplayPipeline.h"\n'
         '#include "hy450/Hy450Picture.h"\n'),
        ("/* Must be called after every display attach/detach cycle */\n"
         "void DrmHwc::FinalizeDisplayBinding() {\n",
         "/* Must be called after every display attach/detach cycle */\n"
         "void DrmHwc::FinalizeDisplayBinding() {\n"
         "  /* HY450: a changed picture curve needs a commit to reach GAMMA_LUT, also on a still screen. */\n"
         "  hy450::StartWatcher([this] { SendRefreshEventToClient(kPrimaryDisplay); });\n"),
    ],
}


def main():
    src, out = sys.argv[1], sys.argv[2]
    tmp = tempfile.mkdtemp()
    try:
        for f in FILES:
            os.makedirs(os.path.join(tmp, os.path.dirname(f)), exist_ok=True)
            shutil.copy(os.path.join(src, f), os.path.join(tmp, f))
        git = lambda *a: subprocess.run(["git", "-C", tmp, *a], check=True, capture_output=True, text=True).stdout
        git("init", "-q")
        git("add", "-A")
        git("-c", "user.name=x", "-c", "user.email=x@x", "commit", "-qm", "base")
        for f, edits in EDITS.items():
            p = os.path.join(tmp, f)
            text = open(p).read()
            for old, new in edits:
                # Android.bp lists DrmAtomicStateManager.cpp twice (the library and its unit test): both need it
                want = 2 if f == "Android.bp" else 1
                if text.count(old) != want:
                    sys.exit(f"{f}: anchor found {text.count(old)} times: {old[:60]!r}")
                text = text.replace(old, new)
            open(p, "w").write(text)
        os.makedirs(os.path.join(tmp, "hy450"))
        for f in ("Hy450Picture.h", "Hy450Picture.cpp"):
            shutil.copy(os.path.join(HERE, "..", "hwc", f), os.path.join(tmp, "hy450", f))
        git("add", "-A")
        diff = git("diff", "--cached")
        open(out, "w", newline="\n").write(diff)
        print(f"wrote {out}: {diff.count(chr(10))} lines")
    finally:
        shutil.rmtree(tmp)


if __name__ == "__main__":
    main()
