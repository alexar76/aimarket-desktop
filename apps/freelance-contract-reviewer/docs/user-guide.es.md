# Freelance Contract Reviewer: guía de uso

[English](user-guide.md) · [Русский](user-guide.ru.md) · **Español** · [Français](user-guide.fr.md) · [简体中文](user-guide.zh.md)

## Qué hace

La aplicación lee el contrato en su ordenador, oculta los nombres, los importes y las fechas, y le muestra el texto que
se enviaría. Nada sale del ordenador hasta que usted lo acepta. Después, una biblioteca de cláusulas revisa las
cláusulas que usted aprobó.

**Estado a 27 de diciembre de 2026.** Aún no hay bibliotecas de cláusulas a la venta en el hub, y modelmarket.dev solo abre
un canal de pago contra un depósito on-chain, que esta versión no puede hacer. Hoy funciona la primera mitad: obtener un texto
limpio y copiarlo con **Copiar este texto**.

```mermaid
flowchart LR
  F["DOCX, TXT o texto pegado"] --> R["Lectura en este ordenador"]
  R --> H["Nombres, importes y fechas ocultos"]
  H --> Y{"Usted lee y corrige"}
  Y -->|"copiar"| C["Texto limpio para su uso"]
  Y -->|"usted acepta"| S["Solo las partes marcadas"]
  S --> B["Hub"]
  B --> P["Proveedor de la biblioteca"]
  P -->|"respuesta con marcadores"| V["Los valores ocultos se restituyen aquí"]
```

## Revisar un contrato

1. Abra **Revisión** y pulse **Elegir archivo**, o pegue el texto y pulse **Usar este texto**.
2. Lea **Qué se enviará**. Las condiciones numeradas están marcadas; las partes del principio y las firmas del final, no.
3. Corríjalo. Pulse × junto a un valor para dejarlo visible. Oculte lo demás con **Ocultar otra palabra o frase**. Las palabras de
   **Siguen visibles y pueden ser nombres** aparecen subrayadas en el texto: oculte las que sean nombres.
4. Pulse **Buscar una biblioteca de cláusulas**. Si hay una, verá su nombre, su precio y su proveedor.
5. Marque la aceptación y envíe. Cualquier cambio del texto quita la marca, porque usted aceptó el texto que había leído.
6. La respuesta usa los marcadores, y la aplicación restituye sus valores en este ordenador.

## Qué se oculta y qué se queda

| Se oculta | Marcador |
|---|---|
| Nombres de personas, empresas, proyectos y productos | `[NAME_1]` |
| Importes en cifras y en letras, y tarifas por hora | `[AMOUNT_1]` |
| Fechas del calendario | `[DATE_1]` |
| Correos electrónicos, teléfonos, enlaces y alias | `[EMAIL_1]`, `[PHONE_1]`, `[LINK_1]` |
| Direcciones postales | `[ADDRESS_1]` |
| Cuentas bancarias, tarjetas, números fiscales y de registro, direcciones de criptomonedas | `[NUMBER_1]` |

Cada valor tiene un único marcador en todo el contrato, así que la cláusula sigue diciendo quién debe qué a quién.

Se queda lo que la revisión necesita: los porcentajes, los plazos como «30 días», los números de leyes y artículos, el
país o estado cuya ley se aplica y los papeles como «Cliente».

## Qué puede pasar por alto la búsqueda

- Un nombre que solo aparece como primera palabra de una frase. Figura en **Siguen visibles y pueden ser nombres**.
- Nombres en una escritura sin mayúsculas, como el chino o el árabe. La aplicación lo avisa.
- Nombres sueltos en un texto alemán, donde todos los sustantivos llevan mayúscula. También lo avisa.
- Una descripción que señala a una persona sin nombrarla, como «el único dentista del pueblo».

La búsqueda está probada con contratos en inglés, ruso y español, y con frases sueltas en alemán y francés. Lea el texto
antes de enviarlo.

## Qué sale del ordenador

| Paso | Qué se envía |
|---|---|
| Elegir el archivo, ocultar, copiar | Nada |
| **Buscar una biblioteca de cláusulas** | Una frase de búsqueda fija y la categoría «legal», nada del contrato |
| Enviar | Las partes marcadas, tal como se muestran. El archivo y su nombre no se envían |

El hub y el proveedor pueden leer lo que envía: no se usa ningún enclave. El hub firma un recibo con los resúmenes
criptográficos (digest) de la entrada y de la respuesta.

## Archivos

- DOCX y TXT (UTF-8 o UTF-16), hasta 10 MB y 200 000 caracteres.
- Para un PDF, ábralo, copie el texto y péguelo. Un escaneo no tiene texto que copiar.
- De un DOCX se lee el texto principal. Los encabezados, pies de página, notas al pie y comentarios no se leen.

## Si algo falla

| Mensaje | Qué hacer |
|---|---|
| Para buscar una biblioteca, añada la clave de la cartera en Ajustes. No se envió nada. | Guarde una clave en **Ajustes** |
| Ahora nadie vende una biblioteca de cláusulas en el hub. No se envió nada del contrato. Puede copiar el texto sin nombres y usarlo en otro sitio. | Pulse **Copiar este texto** |
| El texto no está en UTF-8. Guárdelo en UTF-8 o pegue el texto. | Guarde de nuevo el archivo en UTF-8 |
| Aquí solo se leen .docx y .txt. De un PDF, copie el texto y péguelo. | Convierta un `.doc` antiguo en `.docx` |

Una observación es una pista, no asesoramiento jurídico.

[Casos de uso](user-cases.md) · [Integración del SDK](sdk-integration.md) · [Arquitectura](architecture.md) (en inglés)
