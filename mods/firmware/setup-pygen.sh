set -e
mkdir -p ~/ota-tools/pygen
cd ~/ota-tools/update_engine
ls update_metadata.proto
protoc --python_out=$HOME/ota-tools/pygen update_metadata.proto
python3 -c "import sys; sys.path.insert(0,'$HOME/ota-tools/pygen'); import update_metadata_pb2 as m; print('proto OK', [f.name for f in m.PartitionUpdate.DESCRIPTOR.fields][:8])"
