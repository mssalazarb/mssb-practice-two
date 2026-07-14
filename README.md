# Caso Practico 2 — Automatizacion de despliegues en entornos Cloud

Despliegue totalmente automatizado en Microsoft Azure mediante **Terraform** (infraestructura)
y **Ansible** (configuracion y despliegue de aplicaciones), orquestado end-to-end desde
**GitHub Actions**, con las imagenes de contenedor construidas con **Docker** y publicadas en un
**Azure Container Registry (ACR)** privado.

## Arquitectura

```mermaid
flowchart TB
    subgraph GH["GitHub Actions (nodo de control)"]
        WF["Workflow deploy.yml<br/>Terraform + Docker + Ansible"]
    end

    subgraph Azure["Azure - Resource Group rg-casopractico2"]
        ACR["Azure Container Registry<br/>webapp/nginx:casopractico2<br/>flaskapp/app:casopractico2"]

        subgraph VM["VM Debian 12 (Standard_B1s)"]
            Podman["Podman<br/>contenedor Nginx<br/>TLS x509 + htpasswd<br/>servicio systemd"]
        end

        subgraph AKS["AKS - 1 nodo (Standard_B2s)"]
            Pod["Pod Flask + SQLite"]
            PVC[("PVC - managed-csi")]
            Pod --- PVC
        end
    end

    Internet(("Internet"))

    WF -- "Service Principal (ARM_*)" --> Azure
    WF -- "docker build/push" --> ACR
    WF -- "SSH (Ansible)" --> VM
    WF -- "kubeconfig (Ansible)" --> AKS
    ACR -- "podman pull" --> Podman
    ACR -- "imagePullSecret" --> Pod
    Internet -- "HTTPS 443 + Basic Auth" --> Podman
    Internet -- "HTTP 80 (LoadBalancer)" --> Pod
```

> Nota: este diagrama Mermaid es documentacion tecnica del repositorio. Para el **informe PDF**
> entregable, el enunciado exige que los diagramas sean realizados por el alumno (a mano o con
> una herramienta como draw.io/Excalidraw): usa este diagrama como referencia, no lo copies
> literalmente en el PDF.

## Estructura del repositorio

```
.
├── terraform/          # Infraestructura como codigo (ACR, red, VM, AKS)
│   └── bootstrap/       # Mini-configuracion, una sola vez: storage del tfstate remoto
├── docker/
│   ├── webapp/          # Imagen 1: Nginx (TLS + htpasswd) para el contenedor Podman
│   └── flaskapp/        # Imagen 2: Flask + SQLite para el Pod en AKS
├── ansible/             # Gestion de la configuracion y despliegue de ambas apps
│   └── templates/       # Manifiestos Kubernetes (Jinja2) aplicados via kubernetes.core.k8s
└── .github/workflows/   # deploy.yml (aprovisiona todo) y teardown.yml (destruye todo)
```

## Requisitos previos

- Cuenta de estudiante de Azure activa (credito $100).
- Un repositorio en GitHub (publico, tal y como exige el enunciado) donde subir este codigo.
- Un Service Principal de Azure con permisos de `Contributor` sobre la suscripcion:

  ```bash
  az ad sp create-for-rbac \
    --name "sp-casopractico2" \
    --role "Contributor" \
    --scopes "/subscriptions/<SUBSCRIPTION_ID>" \
    --json-auth
  ```

  Anota `clientId`, `clientSecret`, `subscriptionId` y `tenantId` de la salida.

- Un par de claves SSH dedicado a este proyecto (no reutilices tu clave personal):

  ```bash
  ssh-keygen -t ed25519 -f ./casopractico2_key -C "casopractico2" -N ""
  ```

## Configuracion de GitHub

### Secrets (Settings → Secrets and variables → Actions → Secrets)

| Secret | Valor |
|---|---|
| `ARM_CLIENT_ID` | `clientId` del Service Principal |
| `ARM_CLIENT_SECRET` | `clientSecret` del Service Principal |
| `ARM_SUBSCRIPTION_ID` | `subscriptionId` |
| `ARM_TENANT_ID` | `tenantId` |
| `SSH_PUBLIC_KEY` | contenido de `casopractico2_key.pub` |
| `SSH_PRIVATE_KEY` | contenido de `casopractico2_key` (clave privada) |
| `WEBAPP_BASIC_AUTH_PASSWORD` | (opcional) password para el usuario `student` del sitio web; si no se define se usa un valor por defecto |

### Variables (Settings → Secrets and variables → Actions → Variables)

| Variable | Valor |
|---|---|
| `TFSTATE_STORAGE_ACCOUNT` | nombre del Storage Account creado por `terraform/bootstrap` |
| `TFSTATE_RESOURCE_GROUP` | opcional, por defecto `rg-casopractico2-tfstate` |
| `TFSTATE_CONTAINER` | opcional, por defecto `tfstate` |

## Paso a paso

1. **Bootstrap del estado remoto de Terraform** (una sola vez, local o en un runner con `az login`):

   ```bash
   cd terraform/bootstrap
   terraform init
   terraform apply
   ```

   Copia el valor de `storage_account_name` de la salida y guardalo como variable de repositorio
   `TFSTATE_STORAGE_ACCOUNT` en GitHub.

2. **Configura los Secrets/Variables** de GitHub descritos arriba.

3. **Sube el repositorio a GitHub** (publico) — ver seccion siguiente.

4. **Ejecuta el workflow `Deploy Caso Practico 2`** desde la pestaña Actions (`workflow_dispatch`).
   Este workflow:
   - Autentica contra Azure con el Service Principal.
   - Ejecuta `terraform apply` (ACR + red + VM + AKS).
   - Construye y publica ambas imagenes Docker en el ACR.
   - Ejecuta Ansible: configura Podman + Nginx en la VM y despliega la app Flask en AKS.
   - Publica en el resumen del workflow las direcciones de acceso.

5. **Verifica los recursos** (ver seccion "Verificacion").

6. **Cuando termines**, ejecuta el workflow `Teardown Caso Practico 2` (requiere escribir
   `destroy` como confirmacion) para eliminar toda la infraestructura y no consumir credito.

## Conectar el repositorio remoto (GitHub)

```bash
git init
git add .
git commit -m "Caso practico 2: infraestructura y aplicaciones automatizadas"
git branch -M main
git remote add origin <URL_DE_TU_REPO_GITHUB>
git push -u origin main
```

Recuerda: el repositorio debe ser **publico** y no debe modificarse tras la fecha de entrega.

## Verificacion

**En local, antes de gastar credito de Azure:**

```bash
# Imagenes Docker
docker build -t webapp:casopractico2 docker/webapp && docker run --rm -p 8443:443 webapp:casopractico2
curl -k -u student:CasoPractico2! https://localhost:8443/

docker build -t flaskapp:casopractico2 docker/flaskapp && docker run --rm -p 5000:5000 flaskapp:casopractico2
curl http://localhost:5000/health

# Terraform
cd terraform && terraform fmt -check && terraform validate

# Ansible
cd ansible && cp hosts.example hosts && ansible-playbook playbook.yml --syntax-check
```

**Tras ejecutar el workflow de despliegue:**

```bash
# Web en Podman (TLS autofirmado -> -k, autenticacion basica)
curl -k -u student:<password> https://<vm_public_ip>/

# App en AKS (IP publica del Service LoadBalancer, ver resumen del workflow
# o "kubectl get svc -n casopractico2")
curl http://<aks_lb_ip>/

# Comprobar que las notas persisten: crea una nota, borra el pod, verifica
# que la nota sigue apareciendo (demuestra el PVC).
```

## Licencia

Este proyecto se distribuye bajo licencia [MIT](LICENSE): permite el uso, copia, modificacion
y distribucion, incluso con fines comerciales, siempre que se conserve el aviso de copyright y
la nota de licencia. No ofrece ninguna garantia sobre el software.
