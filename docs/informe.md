<!--
Borrador del informe entregable (PDF). Al exportar a Word/PDF, usa fuente
Calibri 12 e interlineado 1,5 tal y como exige el enunciado. Sustituye cada
placeholder [ENTRE CORCHETES] con tu contenido real. Los diagramas deben
ser dibujados por ti (draw.io, Excalidraw, papel + foto, etc.) — el diagrama
Mermaid del README es solo una referencia técnica, no lo copies tal cual.
-->

# Caso Practico 2: Automatizacion de despliegues en entornos Cloud

**Autor:** [TU NOMBRE]
**Fecha:** [FECHA DE ENTREGA]
**Repositorio:** [URL PUBLICA DEL REPOSITORIO GIT]

## 1. Introduccion

[Breve resumen: qué se ha desplegado, con qué herramientas (Terraform, Ansible, Docker,
GitHub Actions) y en qué proveedor Cloud (Microsoft Azure).]

## 2. Arquitectura y diagramas

[Inserta aqui tu(s) diagrama(s) propio(s) mostrando: Resource Group, ACR, VM + Podman,
AKS + Pod + PVC, flujos de red (Internet -> VM / Internet -> LoadBalancer), y el pipeline de
GitHub Actions que orquesta Terraform + Docker + Ansible.]

[Diagrama 1: arquitectura de infraestructura en Azure]

[Diagrama 2: pipeline de CI/CD (GitHub Actions)]

## 3. Proceso de despliegue

### 3.1 Infraestructura (Terraform)

- Recurso de estado remoto (`terraform/bootstrap`): Resource Group + Storage Account + Container
  para el `tfstate`, ejecutado una unica vez.
- Recursos principales (`terraform/`):
  - Resource Group `rg-casopractico2`.
  - Red virtual con dos subredes (VM y AKS) y NSG (22/80/443).
  - Azure Container Registry (SKU Basic, acceso publico + autenticacion mediante credenciales
    admin).
  - Maquina virtual Debian 12 (`Standard_B1s`, 1 vCPU) con IP publica, autenticacion SSH por
    clave.
  - Cluster AKS de 1 nodo (`Standard_B2s`, 2 vCPU) con identidad administrada y rol `AcrPull`
    sobre el ACR.
- [Describe aqui los requisitos que tuviste que cumplir: cuenta de estudiante, cuotas de CPU,
  Service Principal, etc.]

### 3.2 Imagenes de contenedor (Docker)

- `docker/webapp`: imagen Nginx que incluye el contenido estatico, un certificado X.509
  autofirmado y un fichero `htpasswd`, generados en tiempo de build.
- `docker/flaskapp`: imagen Flask con SQLite, usada para demostrar almacenamiento persistente.
- Ambas imagenes se publican en el ACR bajo carpetas distintas (`webapp/` y `flaskapp/`) con el
  tag `casopractico2`.

### 3.3 Configuracion y despliegue de aplicaciones (Ansible)

- `ansible/podman-vm.yml`: instala Podman, configura el firewall del host (`ufw`), inicia sesion
  en el ACR y ejecuta el contenedor Nginx como servicio `systemd` persistente a reinicios.
- `ansible/aks-app.yml`: crea el namespace, el secreto de acceso al ACR (imagePullSecret), el
  PersistentVolumeClaim, el Deployment y el Service (`LoadBalancer`) de la aplicacion Flask.

### 3.4 Orquestacion (GitHub Actions)

- `.github/workflows/deploy.yml`: ejecuta, en un unico job encadenado, `terraform apply`,
  construccion y publicacion de imagenes, y los playbooks de Ansible.
- `.github/workflows/teardown.yml`: destruye toda la infraestructura bajo demanda
  (`terraform destroy`), para no agotar el credito de la suscripcion de estudiante.

### 3.5 Recursos resultantes en Azure

[Pega aqui la salida de `az resource list --resource-group rg-casopractico2 -o table` o una
captura del Resource Group en el portal, junto con una breve descripcion de cada recurso.]

## 4. Descripcion de las aplicaciones desplegadas

### 4.1 Aplicacion sobre Podman

[Describe el contenido servido, cómo se accede (HTTPS + Basic Auth), usuario/credenciales
utilizadas (sin publicar la contraseña real de produccion) y cómo se gestiona el servicio
(`systemctl start/stop container-casopractico2-webapp`).]

### 4.2 Aplicacion sobre Kubernetes (AKS)

[Describe la aplicacion Flask + SQLite, cómo se comprueba la persistencia (crear una nota,
eliminar el pod, comprobar que la nota persiste gracias al PVC) y cómo se accede desde
Internet (IP publica del Service `LoadBalancer`).]

## 5. Problemas encontrados y soluciones

[Describe aqui cualquier problema real que hayas encontrado durante el despliegue (cuotas de
Azure, errores de autenticacion, timeouts del LoadBalancer, etc.), cómo lo solucionaste y las
referencias utilizadas en formato APA. Ejemplo de formato de referencia APA:]

> Microsoft. (2024). *Azure Kubernetes Service (AKS) documentation*. Microsoft Learn.
> https://learn.microsoft.com/azure/aks/

[Si algún problema no se ha podido resolver, analiza la causa y propone soluciones o siguientes
pasos.]

## 6. Licencia

Este proyecto se distribuye bajo licencia **MIT** (ver fichero `LICENSE` en el repositorio).

- **Permite:** uso, copia, modificacion, fusion, publicacion, distribucion y sublicencia del
  software, incluso con fines comerciales.
- **Restricciones:** debe conservarse el aviso de copyright y el texto de la licencia en todas
  las copias o partes sustanciales del software.
- **Garantia:** el software se ofrece "tal cual", sin ninguna garantia de ningun tipo.
