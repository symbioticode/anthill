# 🐜 ANTHILL - Distributed Financial Intelligence Platform

[![NixOS](https://img.shields.io/badge/NixOS-24.05-blue.svg)](https://nixos.org)
[![Proxmox](https://img.shields.io/badge/Proxmox-7.0+-orange.svg)](https://www.proxmox.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Version](https://img.shields.io/badge/Version-1.2.0-yellow.svg)](CHANGELOG.md)
[![Status](https://img.shields.io/badge/Status-Proof_of_Concept-blue.svg)](docs/architecture/v1.2-architecture-overview.md)

---

## 🎯 Vision

> **"L'intelligence collective émerge de règles locales simples"**

ANTHILL est une plateforme distribuée d'intelligence financière qui s'inspire des systèmes biologiques les plus efficaces - colonies de fourmis, réseaux mycéliens, essaims d'oiseaux - pour générer de la connaissance financière quantitative de manière décentralisée et résiliente.

**Version actuelle**: v1.2 - Proof of Concept sur architecture VM/Proxmox

---

## 🌟 Pourquoi ANTHILL ?

### Le Problème

La finance quantitative moderne souffre de trois maux critiques:

1. **Fragmentation de la connaissance** - Données enfermées derrière des paywalls (Bloomberg à $24,000/an)
2. **Complexité croissante** - 50+ hypothèses à tester simultanément (spectral, topologique, quantique)
3. **Silos propriétaires** - Algorithmes opaques, recherche inaccessible

### La Solution ANTHILL

Une infrastructure **open source**, **distribuée**, **auto-organisée** qui:

- ✅ Démocratise l'accès aux données financières
- ✅ Parallélise la recherche quantitative
- ✅ S'adapte et se répare automatiquement
- ✅ Émerge des insights qu'aucun nœud ne possède seul

**Voir**: [Vision & Philosophie complète](docs/anthill_vision_et_philosophie.md) pour comprendre le **pourquoi** profond de ce projet.

---

## 🏗️ Architecture v1.2

### Paradigme: Template VM → Flotte Clonée

```
┌─────────────────────────────────────────────┐
│           PROXMOX HOST                      │
│                                             │
│  ┌────────────────────────────────────┐    │
│  │  anthill-template (VM)             │    │
│  │  • NixOS 24.05                     │    │
│  │  • Base services                   │    │
│  │  • Dev tools                       │    │
│  └─────────────┬──────────────────────┘    │
│                │ Clone & Specialize         │
│     ┌──────────┼──────────┐                │
│     ▼          ▼          ▼                │
│  ┌───────┐ ┌───────┐ ┌───────┐            │
│  │scout-01│ │scout-02│ │scout-03│          │
│  │Coord.  │ │Collect │ │Analyze │          │
│  └───────┘ └───────┘ └───────┘            │
└─────────────────────────────────────────────┘
```

### Rôles des Scouts

| Scout | Rôle | Services Principaux |
|-------|------|---------------------|
| **scout-01** | Coordinator | PostgreSQL, Web UI, API coordination |
| **scout-02** | Data Collector | Yahoo Finance, Alpha Vantage, Cache |
| **scout-03** | Analyzer | Corrélations, Volatilité, Anomalies |

**Détails complets**: [Architecture Overview v1.2](docs/architecture/v1.2-architecture-overview.md)

---

## 🚀 Quick Start (30 minutes)

### Prérequis

- **Proxmox VE** 7.0+ installé
- **3 machines** (physiques ou VMs) avec:
  - 4-8 GB RAM chacune
  - 50-100 GB stockage
  - Réseau Gigabit
- **ISO NixOS** 24.05+ uploadé dans Proxmox

### Installation Rapide

#### 1. Créer la VM Template

```bash
# Sur votre machine de développement
git clone https://github.com/symbioticode/anthill.git
cd anthill

# Créer la template VM dans Proxmox
./scripts/setup/create-vm-template.sh
```

#### 2. Installer NixOS sur Template

```bash
# Démarrer la VM template dans Proxmox
# Console: installer NixOS avec notre flake
nixos-install --flake github:symbioticode/anthill#anthill-template
```

#### 3. Cloner les Scouts

```bash
# Cloner depuis le template
./scripts/setup/clone-scout.sh scout-01 coordinator
./scripts/setup/clone-scout.sh scout-02 data-collector
./scripts/setup/clone-scout.sh scout-03 analyzer
```

#### 4. Déployer la Configuration

```bash
# Sur chaque scout
nixos-rebuild switch --flake .#scout-01
nixos-rebuild switch --flake .#scout-02
nixos-rebuild switch --flake .#scout-03
```

#### 5. Vérifier

```bash
# Vérifier le statut de la flotte
./scripts/management/fleet-status.sh

# Accéder à l'interface web
firefox http://scout-01:8080
```

**Guide complet**: [Quickstart Deployment](docs/deployment/v1.2-quickstart.md)

---

## 📁 Structure du Projet

```
anthill/
├── docs/                          # Documentation
│   ├── architecture/              # Design & vision
│   │   ├── v1.2-architecture-overview.md
│   │   ├── v1.1-technical-reference.md
│   │   └── v2.0-colony-vision.md
│   ├── deployment/                # Guides installation
│   │   ├── v1.2-quickstart.md
│   │   └── v1.2-proxmox-setup.md
│   └── operations/                # Maintenance
│       ├── fleet-management.md
│       └── monitoring.md
│
├── flakes/                        # Configurations NixOS
│   ├── base/
│   │   └── template.nix           # Template VM
│   └── scouts/
│       ├── coordinator.nix        # Scout-01 config
│       ├── data-collector.nix     # Scout-02 config
│       └── analyzer.nix           # Scout-03 config
│
├── modules/                       # Modules réutilisables
│   ├── anthill-base.nix           # Configuration commune
│   └── services/
│       ├── coordinator.nix
│       ├── data-collection.nix
│       └── analysis.nix
│
├── hosts/                         # Configs spécifiques scouts
│   ├── scout-01.nix
│   ├── scout-02.nix
│   └── scout-03.nix
│
├── scripts/                       # Automation
│   ├── setup/                     # VM creation & cloning
│   ├── deployment/                # Fleet deployment
│   └── management/                # Operations
│
├── flake.nix                      # Point d'entrée NixOS
├── flake.lock                     # Versions verrouillées
├── README.md                      # Ce fichier
├── ARCHITECTURE.md                # Vue technique simplifiée
├── CONTRIBUTING.md                # Guide contribution
├── CHANGELOG.md                   # Historique versions
└── LICENSE                        # MIT License
```

---

## 🎯 Cas d'Usage

### 1. Recherche Quantitative Distribuée

```bash
# Tester une hypothèse sur 10+ actifs en parallèle
anthill-cli test-hypothesis --method spectral-emergence \
  --symbols BTC,ETH,SPY,QQQ,GLD,PAXG \
  --scouts 3
```

### 2. Surveillance de Marché en Temps Réel

```bash
# Collecter et analyser les données en continu
anthill-cli start-monitoring \
  --sources yahoo,alphavantage \
  --metrics correlation,volatility \
  --alerts anomaly-detection
```

### 3. Backtesting de Stratégies

```bash
# Tester une stratégie DCA vs Buy&Hold
anthill-cli backtest \
  --strategy dca-monthly \
  --benchmark buy-hold-50-50 \
  --period 2020-01-01:2024-12-31
```

### 4. Laboratoire de Morphismes Topologiques

Tester les 4 morphismes QAAF (Quantitative Adaptative Algorithmic Framework):
- **Morphisme de Persistance** (ψ_P)
- **Morphisme de Cohérence** (ψ_C)
- **Morphisme de Stabilité** (ψ_S)
- **Morphisme d'Adaptabilité** (ψ_A)

**Voir**: [Vision & Philosophie - Ambition Scientifique](docs/anthill_vision_et_philosophie.md#-lambition-scientifique-sous-jacente)

---

## 📊 Services par Scout

### Scout-01: Coordinator

**Responsabilités**: Orchestration centrale, base de données, supervision

**Services**:
- PostgreSQL 15 (master database)
- Interface web Flask/FastAPI (port 8080)
- API de coordination REST
- Health monitoring dashboard
- Service registry

**Ressources**: 6-8 GB RAM, 4 cores, 100 GB storage

---

### Scout-02: Data Collector

**Responsabilités**: Acquisition de données externes, validation

**Services**:
- Yahoo Finance collector
- Alpha Vantage collector
- Pipeline de validation
- Cache local (Redis/SQLite)
- Data quality metrics

**Ressources**: 4 GB RAM, 2 cores, 50 GB storage

---

### Scout-03: Analyzer

**Responsabilités**: Calculs métriques, détection de patterns

**Services**:
- Correlation matrix computation
- Volatility engine (Historical, EWMA, GARCH)
- Anomaly detection (Z-score, Isolation Forest)
- Performance metrics (Sharpe, Sortino, Calmar)
- Alert system

**Ressources**: 8 GB RAM, 4 cores, 50 GB storage

---

## 🔄 Flux de Données

```
External APIs (Yahoo, AV)
         │
         ▼
┌─────────────────┐
│   Scout-02      │  Fetch & Validate
│  (Collector)    │  Cache locally
└────────┬────────┘
         │ PostgreSQL
         ▼
┌─────────────────┐
│   Scout-01      │  Store raw data
│ (Coordinator)   │  Coordinate fleet
└────────┬────────┘
         │ Query data
         ▼
┌─────────────────┐
│   Scout-03      │  Compute metrics
│  (Analyzer)     │  Detect anomalies
└────────┬────────┘
         │ Store results
         ▼
┌─────────────────┐
│   Scout-01      │  Persist metrics
│  (Database)     │  Web dashboard
└─────────────────┘
```

---

## 🛠️ Technologies

| Composant | Technologie | Pourquoi |
|-----------|-------------|----------|
| **OS** | NixOS 24.05+ | Déclaratif, reproductible, rollback |
| **Virtualisation** | Proxmox VE | Mature, snapshots, cloning rapide |
| **Containers** | Docker/Podman | Isolation services, déploiement facile |
| **Database** | PostgreSQL 15+ | ACID, time-series, extensions |
| **Web** | Python/FastAPI | Async, rapide, moderne |
| **Config** | Nix Flakes | Hermétique, pinning dépendances |
| **Networking** | systemd-networkd | Intégration native NixOS |

---

## 📚 Documentation

### Pour Commencer
- [🎯 Vision & Philosophie](docs/anthill_vision_et_philosophie.md) - **Commence ici**
- [🏗️ Architecture v1.2](docs/architecture/v1.2-architecture-overview.md)
- [🚀 Quickstart Guide](docs/deployment/v1.2-quickstart.md)

### Architecture & Design
- [📖 Technical Reference v1.1](docs/architecture/v1.1-technical-reference.md)
- [🔮 Colony Vision v2.0](docs/architecture/v2.0-colony-vision.md)
- [📐 ARCHITECTURE.md](ARCHITECTURE.md)

### Déploiement
- [⚙️ Proxmox Setup](docs/deployment/v1.2-proxmox-setup.md)
- [📦 VM Template Creation](docs/deployment/v1.2-vm-template-creation.md)
- [🔄 Scout Cloning Guide](docs/deployment/v1.2-scout-cloning.md)

### Opérations
- [🔧 Fleet Management](docs/operations/fleet-management.md)
- [📊 Monitoring Guide](docs/operations/monitoring.md)
- [🚨 Troubleshooting](docs/operations/troubleshooting.md)

---

## 🗺️ Roadmap

### ✅ v1.1 - systemd-nspawn Approach (Completed - Archived)
- Proof of concept avec containers
- Validation architecture modulaire
- Leçons apprises documentées

### ✅ v1.2 - VM/Proxmox Approach (Current - Proof of Concept)
- Template VM + cloning
- 3 scouts spécialisés
- Pipeline de données fonctionnel
- Interface web de supervision

### 🔄 v1.3 - Enhanced Services (Q2 2025)
- [ ] Algorithmes génétiques pour optimisation
- [ ] Backtesting distribué automatisé
- [ ] Intégration données alternatives (sentiment)
- [ ] API publique documentée (OpenAPI)

### 🎯 v2.0 - Colony Architecture (Q3 2025)
- [ ] Git-Ops auto-synchronisation
- [ ] Service discovery dynamique (Consul)
- [ ] Failover automatique
- [ ] Déploiement multi-sites
- [ ] Backup & disaster recovery intégré

### 🚀 v2.1 - Production Ready (Q4 2025)
- [ ] Interface broker réel (Interactive Brokers)
- [ ] Gestion risque avancée
- [ ] Audit trail complet
- [ ] Conformité réglementaire

**Détails**: [CHANGELOG.md](CHANGELOG.md)

---

## 🤝 Contribution

Nous accueillons les contributions ! Voir [CONTRIBUTING.md](CONTRIBUTING.md) pour:

- 📝 Guidelines de contribution
- 🔧 Standards de code
- 🧪 Process de testing
- 📋 Template pull request

### Domaines Recherchés

- **Architecture**: Experts NixOS, Proxmox, systèmes distribués
- **Finance**: Quants, chercheurs en finance quantitative
- **Data Science**: ML engineers, analystes statistiques
- **Documentation**: Rédacteurs techniques, traducteurs

---

## 📜 License

MIT License - Voir [LICENSE](LICENSE)

**Philosophie**: Le code est libre, la connaissance doit être accessible.

---

## 🙏 Remerciements

- **NixOS Community** - Pour l'OS déclaratif révolutionnaire
- **Proxmox Team** - Pour la plateforme de virtualisation robuste
- **Open Finance Community** - Pour l'inspiration et les discussions

---

## 📞 Support & Contact

- **Issues**: [GitHub Issues](https://github.com/symbioticode/anthill/issues)
- **Discussions**: [GitHub Discussions](https://github.com/symbioticode/anthill/discussions)
- **Documentation**: [docs/](docs/)
- **Email**: anthill-project@example.com (à configurer)

---

## 🌟 Pourquoi "ANTHILL" ?

> Une fourmi ne connaît pas le plan global de la colonie, mais la colonie trouve le chemin optimal.
> 
> Un neurone ne comprend pas la conscience, mais le cerveau pense.
> 
> Un scout ANTHILL ne possède pas toute la connaissance financière, mais la flotte génère des insights émergents.

**C'est l'intelligence collective au service de la recherche financière.**

---

## 📈 Statut du Projet

- **Phase**: Proof of Concept v1.2
- **Stabilité**: Experimental (pas encore production-ready)
- **Tests**: En cours de validation
- **Documentation**: 70% complète
- **Prochaine Release**: v1.3 (Q2 2025)

---

## 🎯 Prochaines Étapes pour Vous

1. **Lire** [Vision & Philosophie](docs/anthill_vision_et_philosophie.md) - Comprendre le "pourquoi"
2. **Explorer** [Architecture v1.2](docs/architecture/v1.2-architecture-overview.md) - Comprendre le "comment"
3. **Déployer** [Quickstart](docs/deployment/v1.2-quickstart.md) - Essayer vous-même
4. **Contribuer** [CONTRIBUTING.md](CONTRIBUTING.md) - Rejoindre la colonie

---

**Bienvenue dans la colonie ANTHILL** 🐜

*"The best way to predict the future is to invent it." – Alan Kay*

---

**Document Metadata:**
- **Version**: 1.2.0
- **Last Updated**: 2025-01-15
- **Maintained By**: ANTHILL Project Team
- **Status**: Living Document