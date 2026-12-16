case ":$PATH:" in
	*":$HOME/bin:"*) ;;
	*) export PATH="$HOME/bin:$PATH" ;;
esac

funos() {
	cd -- "${FUN_ROOT:-$HOME/fun}/FunOS/${1:-}"
}

hsdpu() {
	cd -- "${FUN_ROOT:-$HOME/fun}/StorageClient/fungible/dpu/src"
}
