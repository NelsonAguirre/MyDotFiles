#!/bin/bash
# Script para clonar repositorios personales
# Ejecutar después de configurar las claves SSH

set -e

REPOS_DIR=~/Documents/repos

echo "📦 Clonando repositorios en $REPOS_DIR..."

# Crear directorio si no existe
mkdir -p "$REPOS_DIR"
cd "$REPOS_DIR"

# Lista de repositorios
repos=(
    "git@github-NA:NelsonAguirre/agentes-universidad.git"
    "git@github-NA:NelsonAguirre/agentes-PKM.git"
    "git@github-NA:NelsonAguirre/onyx-flow.git"
    "git@github-NA:NelsonAguirre/oc-convodump.git"
)

for repo in "${repos[@]}"; do
    repo_name=$(basename "$repo" .git)
    if [ -d "$repo_name" ]; then
        echo "  ⚠️  $repo_name ya existe, omitiendo..."
    else
        echo "  → Clonando $repo_name..."
        git clone "$repo"
    fi
done

echo "✅ Repositorios clonados en $REPOS_DIR"
