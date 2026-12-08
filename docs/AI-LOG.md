# Bitácora de uso de inteligencia artificial

**Proyecto:** SecureNotes  
**Autor:** Facundo Joel Morcillo  
**Herramienta:** ChatGPT  
**Fecha:** 7 de diciembre de 2026

## Alcance

Utilicé IA como asistencia técnica para el diseño, la configuración, el diagnóstico de errores, la automatización DevSecOps y la documentación. Esta bitácora resume casos representativos de las consultas realizadas y las decisiones tomadas después de probar las propuestas en el laboratorio.

Los prompts y las respuestas se presentan de forma resumida, no como transcripciones completas.

## Registro de consultas y decisiones

| Prompt resumido | Salida de la IA | Decisión | Justificación y validación |
|---|---|---|---|
| Diseñar una aplicación de tres componentes y aplicar hardening a sus contenedores. | Go, Redis, builds multi-stage, usuario non-root, filesystem de solo lectura y eliminación de capabilities. | Aceptada | Arquitectura sencilla y aplicación del mínimo privilegio. Verifiqué el UID, el funcionamiento de la aplicación y la persistencia. |
| Configurar Redis para ejecutarse sin privilegios. | Copiar la configuración a `/etc/redis/redis.conf`. | Rechazada | Redis no podía acceder al archivo debido a los permisos del directorio. Cambié la ubicación sin recurrir a root. |
| Remediar los hallazgos de Trivy y automatizar los controles de seguridad. | Actualizar los paquetes afectados y utilizar Gitleaks, Hadolint, Kube-linter y Trivy en GitHub Actions. | Aceptada | Los nuevos escaneos devolvieron 0 HIGH y 0 CRITICAL. Una prueba intencional confirmó que el pipeline bloqueaba la imagen vulnerable. |
| Restringir la comunicación en Kubernetes y resolver los hallazgos de los linters. | PSS Restricted, NetworkPolicies Default Deny y Pod Anti-Affinity. | Aceptada con modificaciones | Verifiqué las conexiones permitidas y bloqueadas. Utilicé anti-affinity preferida para permitir varias réplicas en un laboratorio de un solo nodo, sin desactivar las reglas de análisis. |
| Publicar, inventariar, firmar y verificar las imágenes aprobadas. | GHCR, Syft, Cosign Keyless con OIDC y referencias por digest. | Modificada | Limité la publicación a ejecuciones manuales, ajusté los permisos temporales de Syft y verifiqué los digests, los tres SBOM y las firmas. |
| Diagnosticar el error `exec format error` al desplegar las imágenes. | Revisar arquitectura, integridad de los binarios y almacenamiento local. | Modificada | Las pruebas descartaron una incompatibilidad de arquitectura y orientaron el diagnóstico al almacenamiento local. Recuperé las imágenes sin cambiar sus digests ni eliminar volúmenes. |
| Implementar un sandbox seguro para IA. | Ollama, Qwen, Python, ejecución non-root y restricciones de egreso. | Modificada | Ajusté el prompt tras una respuesta inicial inadecuada. La inferencia posterior fue funcional y las 15 comprobaciones de seguridad y conectividad fueron exitosas. |

## Caso de una propuesta incorrecta: permisos de Redis

La propuesta inicial consistía en almacenar la configuración en `/etc/redis/redis.conf`. Durante las pruebas, Redis devolvió un error de acceso al archivo (`Permission denied`).

Al ejecutar `ls -ld /etc/redis`, comprobé que el directorio tenía permisos `dr--r--r--`, por lo que el usuario non-root no podía atravesarlo.

Rechacé esa configuración y cambié la ubicación del archivo:

```dockerfile
COPY --chown=0:0 --chmod=0444 redis.conf /etc/securenotes-redis.conf
CMD ["redis-server","/etc/securenotes-redis.conf"]
```

La corrección permitió iniciar Redis manteniendo el UID 10001, la autenticación obligatoria, la persistencia y el filesystem raíz de solo lectura.

No fue necesario ejecutar el servicio como root ni desactivar controles de seguridad.

## Otros ajustes durante la validación

- **Syft:** la ejecución inicial sin privilegios presentó errores de escritura en `/tmp`. Incorporé `--tmpfs /tmp:rw,nosuid,nodev,mode=1777` y mantuve el filesystem raíz de solo lectura, sin montar el socket de Docker.
- **Trivy:** actualicé los paquetes `busybox`, `busybox-binsh` y `ssl_client`. Los escaneos posteriores no detectaron vulnerabilidades HIGH ni CRITICAL, sin recurrir a exclusiones.
- **Docker:** recuperé selectivamente las imágenes afectadas por el error de ejecución. No se determinó de forma concluyente la causa raíz del incidente.

## Evidencias de validación

- [Reportes de vulnerabilidades](../security/reports/final/).
- [Pipeline exitoso](https://github.com/Facundo244/SecureNotes/actions/runs/47934332083).
- [Prueba intencional del Security Gate](https://github.com/Facundo244/SecureNotes/actions/runs/47939282394).
- [Digests de las imágenes](../security/images/image-digests.txt).
- [Inventarios SBOM](../security/sbom/).
- [Verificación de firmas](../security/signatures/).
- [Evidencias del sandbox de IA](../bonus/evidencias/).
- [Informe PDF de seguridad](SecureNotes_Evidencias_de_seguridad.pdf).

## Conclusión

Las propuestas de IA se evaluaron mediante pruebas funcionales, análisis de seguridad y revisión de configuraciones. Las que no funcionaron se modificaron o rechazaron sin debilitar los controles establecidos.

La responsabilidad de implementar, verificar y justificar las decisiones técnicas corresponde al autor del proyecto. No se incluyeron contraseñas, claves privadas ni tokens de acceso en esta bitácora.
