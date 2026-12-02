for t in git gcc g++ make cmake protoc java jadx apktool brotli xz unzip python3; do
  printf '%-8s ' "$t"; command -v "$t" || echo missing
done
dpkg -l 2>/dev/null | awk '/libbrotli-dev|libprotobuf-dev|libbz2-dev|libgtest|default-jdk|openjdk/ {print $2, $3}'
