# Bootstrap

Se ejecuta **una sola vez** con credenciales de administrador. No lo corre el workflow.

Crea:

- bucket S3 para el state remoto (versionado, cifrado, privado);
- proveedor OIDC de GitHub;
- rol `yourspotify-github-deploy` con permisos para el proyecto;
- budget mensual de $5 con avisos al 20 % ($1) y 100 % ($5).

## Pasos

1. Configurá credenciales reales de AWS con permisos de administrador.
2. Exportá el correo del budget (obligatorio; no se commitea):
   ```bash
   export TF_VAR_budget_email="tu-correo@ejemplo.com"
   # fish: set -gx TF_VAR_budget_email "tu-correo@ejemplo.com"
   ```
3. Ejecutá:

```bash
terraform init
terraform plan -out=tfplan
terraform apply tfplan
terraform output
```

4. Guardá `terraform.tfstate` de este directorio fuera de git. Es el state del bootstrap; si se pierde, hay que importar el bucket y el rol.
5. En GitHub:

- Settings → Environments → New environment `production`.
- Si el plan lo permite, agregá required reviewers y limitá las deployment branches a `main`.
- En el plan gratuito con repo privado, GitHub no permite required reviewers: el workflow ya limita a `main` y `destroy` pide confirmación.
- Settings → Secrets and variables → Actions → Variables:
  - `AWS_ROLE_ARN` = salida `deploy_role_arn`.
  - `TF_STATE_BUCKET` = salida `state_bucket_name`.
- Secret opcional `ALARM_EMAIL` para las alertas de Lambda.

## Notas

- Si el proveedor OIDC de GitHub ya existe en la cuenta, el apply falla. Hay que importarlo o reutilizarlo.
- El budget existe antes de producción a propósito: protege el primer apply.
- No destruyas este directorio en el flujo normal: el state, el rol y el budget deben sobrevivir a producción.
- El state de bootstrap es local y no se commitea. Si se pierde, los recursos siguen en AWS y hay que importarlos o borrarlos a mano.

## Destruir todo

1. Destruí producción primero (`infrastructure` → `destroy`).
2. Verificá que no queden recursos de la app con AWS CLI o la consola.
3. Para borrar el bootstrap hay que vaciar el state bucket (incluidas las versiones) antes de destruirlo, porque tiene `force_destroy = false`. Después:

```bash
terraform destroy -auto-approve
rm -f terraform.tfstate*
```

También se puede borrar a mano el bucket, el rol, el OIDC provider y el budget, y después eliminar el state local. Las variables de GitHub quedan apuntando a recursos inexistentes; hay que recrearlas si se vuelve a desplegar.

## Lección de state

Después de cada `apply`, verificá `terraform state list`. Un `destroy` que responde “No changes” con recursos todavía existentes significa que el state está vacío o desincronizado: no es que el destroy haya funcionado. En ese caso hay que importar o borrar los recursos huérfanos, no asumir que se limpiaron.
