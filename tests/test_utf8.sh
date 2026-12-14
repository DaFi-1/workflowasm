#!/usr/bin/env bash
# ==============================================================================
# fiftasm: Teste de Decodificação e Renderização UTF-8 / ASCII
# ==============================================================================

echo -e "\n\033[1;37m=== Teste de UTF-8 e ASCII no fiftasm ===\033[0m\n"

# 1. Teste ASCII (Fast-path de 5 instruções)
echo -e "\033[1;32m[1] ASCII Padrão (Fast-path):\033[0m"
echo -e "    ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz"
echo -e "    0123456789 ~!@#$%^&*()_+\`-={}|[]\\\\:\";'<>?,./"

echo ""

# 2. Teste Multibyte em Português (Acentuação Completa)
echo -e "\033[1;33m[2] UTF-8 Português (Acentuação):\033[0m"
echo -e "    Ação, Coração, Café, Órgão, Âncora, Saúde, Imã, Pão"
echo -e "    Á É Í Ó Ú | à è ì ò ù | â ê î ô û | ã õ | ç Ç"

echo ""

# 3. Teste Multibyte Internacional e Símbolos
echo -e "\033[1;35m[3] Símbolos Matemáticos e Internacionais:\033[0m"
echo -e "    Grego:       α β γ δ ε ζ η θ ι κ λ μ ν ξ ο π ρ σ τ υ φ χ ψ ω"
echo -e "    Cirílico:    Б Г Д Ж И Й Л П Ф Ц Ч Ш Щ Ъ Ы Ь Э Ю Я"
echo -e "    Matemática:  ∀ x ∈ ℝ: √(x²) = |x|, ∑ i = n(n+1)/2, ∫ f(x)dx, ∞ ≠ 0"
echo -e "    Setas:       ← ↑ → ↓ ↔ ↕ ⇐ ⇑ ⇒ ⇓ ⇔ ⇕"
echo -e "    Checkmarks:  ✓ ✔ ✕ ✖ ✗ ✘ ✚"

echo ""
