set -e
cd ~/ota-tools
# bspatch (BSDF2 with brotli/bz2 support)
[ -f bsdiff/libbspatch.so ] || make -C bsdiff -j"$(nproc)" bspatch libbspatch.so libbsdiff.so >/dev/null
echo "bspatch built: $(ls -l bsdiff/bspatch | awk '{print $5}') bytes"
# puffin binary: library sources + puffpatch/puffdiff + main
cd puffin
mkdir -p gen && protoc --cpp_out=gen --proto_path=.. ../puffin/src/puffin.proto
SRCS="bit_reader bit_writer extent_stream file_stream huffer huffman_table memory_stream puffer puff_reader puff_writer puffin_stream utils puffpatch puffdiff main"
OBJS=""
for s in $SRCS; do
  g++ -O2 -std=c++17 -fPIC -w -I.. -I. -Isrc/include -Igen -I../bsdiff/include -c src/$s.cc -o gen/$s.o
  OBJS="$OBJS gen/$s.o"
done
g++ -O2 -std=c++17 -w -Igen -c gen/puffin/src/puffin.pb.cc -o gen/puffin.pb.o
g++ -o puffin $OBJS gen/puffin.pb.o -L../bsdiff -Wl,-rpath,$HOME/ota-tools/bsdiff -lbspatch -lbsdiff \
    -lgflags -lglog -lprotobuf-lite -lbrotlienc -lbrotlidec -lbz2 -ldivsufsort -ldivsufsort64 -lpthread
echo "puffin built: $(ls -l puffin | awk '{print $5}') bytes"
./puffin --help 2>&1 | grep -E 'operation' | head -3
