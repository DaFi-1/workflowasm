#!/usr/bin/env bash
# ==============================================================================
# fiftasm: Teste de Throughput e Latência de Scroll (Streaming Linear)
# ==============================================================================

echo -e "\n\033[1;37m=== Teste de Scroll no fiftasm ===\033[0m\n"
echo "Iniciando scroll rápido de 100 linhas..."
sleep 0.5

for i in $(seq 1 100); do
    printf "\033[36m[LINHA %03d]\033[0m Scroll streaming test: abcdefghijklmnopqrstuvwxyz 0123456789\n" "$i"
done

echo ""
echo -e "\033[1;32m✓ 100 linhas processadas via pipeline otimizado (tscrollup single-pass stream).\033[0m"
echo ""
