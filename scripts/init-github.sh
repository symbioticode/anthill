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
echo "🔍 Recherche de la clé GPG disponible..."
GPG_KEY_ID=$(gpg --list-secret-keys --keyid-format=long "$EMAIL" 2>/dev/null | grep sec | awk '{print $2}' | cut -d'/' -f2)

if [ -z "$GPG_KEY_ID" ]; then
  echo "🔏 Aucune clé GPG trouvée pour $EMAIL. Génération d'une nouvelle clé..."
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
  GPG_KEY_ID=$(gpg --list-secret-keys --keyid-format=long "$EMAIL" | grep sec | awk '{print $2}' | cut -d'/' -f2)
fi

echo "🧷 Configuration Git avec la clé GPG $GPG_KEY_ID..."
git config --global user.name "$NAME"
git config --global user.email "$EMAIL"
git config --global user.signingkey "$GPG_KEY_ID"
git config --global commit.gpgsign true
git config --global gpg.program gpg

echo "📋 Clé publique GPG :"
gpg --armor --export "$EMAIL"
echo "👉 Ajoutez-la à GitHub : https://github.com/settings/keys"

# === TEST DE SIGNATURE ===
echo "🧪 Test de signature GPG..."
export GPG_TTY=$(tty)
echo "test" | gpg --local-user "$GPG_KEY_ID" --clearsign || {
  echo "❌ Échec de la signature GPG. Vérifiez votre configuration."
  exit 1
}

# === COMMIT ET PUSH ===
echo "📝 Commit signé du script..."
git add init-github.sh
git commit -S -m "✨ Ajout du script d'initialisation GitHub avec SSH + GPG"

echo "🚀 Push vers GitHub..."
git push -u origin "$BRANCH_NAME"

echo "✅ Initialisation complète et sécurisée !"

