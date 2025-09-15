#!/usr/bin/env bash

# === CONFIGURATION ===
REPO_URL="https://github.com/symbioticode/anthill.git"
REPO_NAME="anthill"
BRANCH_NAME="version-1.2"
EMAIL="corail.synergia@proton.me"
NAME="Corail Synergia"

# === CLONAGE DU DÉPÔT ===
echo "📦 Clonage du dépôt GitHub..."
git clone "$REPO_URL"
cd "$REPO_NAME" || exit

# === CRÉATION DE LA BRANCHE ===
echo "🌱 Création de la branche $BRANCH_NAME..."
git checkout -b "$BRANCH_NAME"

# === CONFIGURATION SSH ===
echo "🔐 Génération de la clé SSH..."
ssh-keygen -t ed25519 -C "$EMAIL" -f ~/.ssh/id_ed25519 -N ""

echo "🧠 Ajout de la clé SSH à l'agent..."
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519

echo "📋 Clé publique SSH :"
cat ~/.ssh/id_ed25519.pub
echo "👉 Ajoutez-la à GitHub : https://github.com/settings/keys"

# === CHANGEMENT DE L'URL DU DÉPÔT VERS SSH ===
echo "🔗 Mise à jour de l'URL distante vers SSH..."
git remote set-url origin git@github.com:symbioticode/$REPO_NAME.git

# === CONFIGURATION GPG ===
echo "🔏 Génération de la clé GPG RSA 4096..."
gpg --batch --gen-key <<EOF
%no-protection
Key-Type: RSA
Key-Length: 4096
Subkey-Type: RSA
Subkey-Length: 4096
Name-Real: $NAME
Name-Email: $EMAIL
Expire-Date: 0
EOF

echo "🔍 Récupération de l'ID de la clé GPG..."
GPG_KEY_ID=$(gpg --list-secret-keys --keyid-format=long "$EMAIL" | grep sec | awk '{print $2}' | cut -d'/' -f2)

echo "🧷 Configuration Git pour signer les commits..."
git config --global user.name "$NAME"
git config --global user.email "$EMAIL"
git config --global user.signingkey "$GPG_KEY_ID"
git config --global commit.gpgsign true

echo "📋 Clé publique GPG :"
gpg --armor --export "$EMAIL"

echo "👉 Ajoutez-la à GitHub : https://github.com/settings/keys"

# === PUSH INITIAL ===
echo "🚀 Push de la branche vers GitHub..."
git push -u origin "$BRANCH_NAME"

echo "✅ Initialisation terminée !"
