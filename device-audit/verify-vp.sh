S=4eae9a1842077271d8e07087d324adb76b7741f1402e0835c4110fa8584b58b8
V=<project>/device-audit/verity_root.py
echo "vendor  expect 0cb60937c2de671163b57f75536d8c85497fa04a got $(python3 $V ~/ota-work/new/vendor.img 27461 $S sha1)"
echo "product expect fc2c5a61adf33cd00b26031d27ae3cf1234a3542 got $(python3 $V ~/ota-work/new/product.img 120784 $S sha1)"
