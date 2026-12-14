#!/usr/bin/env bash
# ==============================================================================
# fiftasm: Suíte de Testes Automatizada / Interativa
# ==============================================================================

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$DIR/../fiftasm"

if [ ! -x "$BIN" ]; then
    echo "Erro: binário $BIN não encontrado. Execute 'make' primeiro."
    exit 1
fi

echo "=========================================="
echo "    Iniciando Suíte de Testes: fiftasm    "
echo "=========================================="

# Se houver display X11 disponível e for chamado diretamente, abre no próprio fiftasm
if [ "$1" = "--ranger" ]; then
    "$DIR/test_ranger.sh"
elif [ -n "$DISPLAY" ] && [ "$1" != "--batch" ]; then
    echo "Executando testes no terminal fiftasm..."
    "$BIN" -e bash -c "
        $DIR/test_boxdraw.sh
        $DIR/test_utf8.sh
        $DIR/test_scroll.sh
        echo -e '\033[1;32mTodos os testes concluídos com sucesso!\033[0m Pressione Enter para sair.'
        read
    "
else
    # Modo batch (terminal atual)
    "$DIR/test_boxdraw.sh"
    "$DIR/test_utf8.sh"
    "$DIR/test_scroll.sh"
fi
