# Mini-projet GitLab CI/CD : déployer un site statique avec Docker sur AWS

Pipeline CI/CD qui construit une image Docker nginx, la teste, la publie sur Docker Hub, puis la déploie sur trois serveurs AWS EC2 (Review, Staging, Production), avec des notifications Slack.

**Auteur :** Peterson MOUANDA

## Technologies

| Domaine | Outils |
|---|---|
| CI/CD | GitLab CI/CD (runners GitLab.com) |
| Conteneurs | Docker, Docker Hub, nginx |
| Infrastructure | AWS EC2 (Ubuntu) |
| Déploiement | SSH par clé |
| Notifications | Slack (webhook et application GitLab for Slack) |
| Code source | GitLab et GitHub |

## Architecture du pipeline

```mermaid
flowchart LR
    A[git push] --> B[build] --> C[test] --> D[release<br/>Docker Hub]
    D -->|feature/*| E[Review]
    D -->|staging| F[Staging]
    D -->|main + validation manuelle| G[Production]
```

| Étape | Job | Rôle |
|---|---|---|
| build | `build` | Construit l'image et la transmet en artifact |
| test | `Test` | Lance le conteneur et vérifie la réponse HTTP 200 |
| release | `Release Image` | Publie l'image sur Docker Hub |
| deploy | `Deploy review`, `Deploy staging`, `Deploy Production` | Télécharge l'image et relance le conteneur sur chaque serveur |

Les trois déploiements partagent le même modèle (`.deploy_app`).

## Stratégie de branches

| Branche | Environnement | Déclenchement |
|---|---|---|
| `feature/*` et autres (ou leur merge request) | Review | Automatique |
| `staging` | Staging | Automatique |
| `main` | Production | Manuel |

Parcours : `feature/*` → merge request vers `staging` → merge request vers `main`.
Chaque image est taguée avec le SHA court du commit.

### Pipelines de merge request

| Événement | Ce qui s'exécute |
|---|---|
| Merge request (source autre que `staging`) | build, test, release, déploiement Review |
| Merge request depuis `staging` | build, test, release, sans déploiement |
| Push ou fusion dans `staging` | build, test, release, déploiement Staging |
| Push ou fusion dans `main` | build, test, release, notification Slack, Production manuelle |

Quand une merge request est ouverte sur une branche autre que `main` ou `staging`, le pipeline de branche est désactivé pour éviter les doublons.

## Mise en place

### Prérequis

- Un compte GitLab et un compte Docker Hub
- Trois instances EC2 Ubuntu avec Docker installé, l'utilisateur `ubuntu` ayant accès à Docker
- Ports 22 (SSH) et 80 (HTTP) ouverts dans le Security Group
- Un espace de travail Slack

### Variables CI/CD

À définir dans **Settings > CI/CD > Variables**. Aucun secret n'est écrit dans le dépôt.

| Variable | Contenu |
|---|---|
| `DOCKER_PASSWORD` | Mot de passe ou token Docker Hub |
| `SSH_PRIVATE_KEY` | Clé privée SSH encodée en base64, sans phrase secrète |
| `SLACK_WEBHOOK_URL` | URL du webhook entrant Slack |

Les adresses des serveurs (`SERVER_IP`) se modifient dans `.gitlab-ci.yml`.

### Lancer le pipeline

```bash
git clone https://gitlab.com/pet242/mini-projet-gitlab-ci-git.git
cd mini-projet-gitlab-ci-git
# adapter DOCKER_USERNAME et les SERVER_IP, puis pousser vers votre projet GitLab
```

## Résultats

### Pipeline réussi
![Pipeline réussi](docs/images/01-pipeline-reussi.png)

### Liste des jobs
![Liste des jobs](docs/images/02-liste-des-jobs.png)

### Log du déploiement en production
![Log du déploiement](docs/images/03-log-deploiement-production.png)

### Conteneur actif sur le serveur
![Conteneur sur le serveur](docs/images/04-conteneur-sur-le-serveur.png)

### Site en ligne
![Site en production](docs/images/05-site-en-production.png)

## Notifications Slack

- **Webhook** : un message à la fin de chaque job, avec son statut et le lien vers les logs.
- **GitLab for Slack** : un message de synthèse sur le pipeline.
- **Validation de la production** : sur `main`, un message signale qu'un déploiement attend un clic.

![Notifications Slack](docs/images/06-notifications-slack.png)

![Intégration active](docs/images/07-integration-gitlab-slack.png)

## Validation avant mise en production

En entreprise, un code ne part généralement pas en production sans un accord explicite. La pratique habituelle :

1. Le développeur ouvre une merge request.
2. Un collègue relit le code et l'approuve.
3. Les changements sont validés sur l'environnement de staging.
4. Une personne autorisée donne son aval pour la mise en production.

Dans ce projet, l'aval est représenté par le déclenchement manuel du job `Deploy Production` (`when: manual`). Pour réserver ce clic à des personnes précises, on peut protéger la branche `main`. L'approbation formelle des déploiements (environnements protégés) est une fonction des offres payantes de GitLab, non configurée ici.

### 1. Slack signale qu'une mise en production attend
![Demande de validation](docs/images/09-slack-production-en-attente.png)

### 2. Le pipeline est bloqué avant la production
![Pipeline en attente](docs/images/10-pipeline-en-attente-de-validation.png)

### 3. Après validation, le déploiement s'exécute
![Pipeline après validation](docs/images/11-pipeline-apres-validation.png)

### 4. Slack confirme le déploiement
![Production déployée](docs/images/12-slack-production-deployee.png)

### 5. Le site est en ligne après la validation
La production répond bien à la suite du déploiement validé manuellement.

![Site en ligne après validation](docs/images/13-site-en-ligne-apres-validation.png)

## Difficultés rencontrées

![Pipeline en échec sur le déploiement](docs/images/08-pipeline-en-echec.png)

| Problème | Solution |
|---|---|
| `SSH_PRIVATE_KEY` non injectée dans les jobs de déploiement | Configuration de la variable CI/CD et encodage de la clé en base64 |
| Adresses IP d'anciennes instances | Mise à jour des `SERVER_IP` |
| Site inaccessible dans le navigateur | Accès en HTTP (port 80) |

## Limites et améliorations possibles

- Ajouter une étape d'analyse de qualité du code
- Activer HTTPS avec un nom de domaine et un certificat
- Utiliser des Elastic IP pour garder des adresses fixes

## Crédits

Site statique : [static-website-example](https://github.com/diranetafen/static-website-example), basé sur le modèle *Dimension* de [HTML5 UP](https://html5up.net) (licence Creative Commons).
