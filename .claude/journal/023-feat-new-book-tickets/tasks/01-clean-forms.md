# Task 01 — Formularios limpios al crear y al cancelar (ticket 37)

Branch: feat/new-book-tickets
Depends on: none
Next: 02

## Objective

«Nuevo libro» y «Nueva edición» quedan limpias al crear o cancelar, y conservan lo escrito
si se sale de ellas de cualquier otra forma.

## Context

- Hoy el estado solo se reinicia al conectarse el componente. El ticket indica que Lightning
  puede mantener viva la página al salir y no volver a conectarla: por eso reaparece lo
  anterior. No está comprobado en la org qué hace exactamente (`UNVERIFIED`), así que el
  resultado tiene que ser el mismo si al volver se reconecta el mismo componente y si no.
- Las specs 021 y 022 decían «la pantalla siempre se abre vacía». El propietario lo cambió
  el 2026-12-28: solo se abre vacía tras crear o cancelar.
- «Limpio» significa los valores iniciales de hoy, incluido lo que guardan los componentes
  hijos (texto y mensaje del ISBN de Google, marcas de error) y los botones, que vuelven a
  estar habilitados y con el texto «Guardar».
- Lo escrito se conserva mientras Lightning mantenga la página abierta. Al recargar el
  navegador se pierde: no se guarda ningún borrador.
- Salir por la barra de navegación desde el aviso «se ha guardado, pero no entero» o desde
  «Corregir la edición» tampoco limpia: al volver sigue lo que había.
- «Cancelar» en la pantalla de error de carga también limpia, así que se vuelve a intentar
  la carga.
- Si se sale con una búsqueda en curso o pendiente, al volver no puede quedar nada
  bloqueado: en el ISBN de Google, «Buscar» vuelve a estar disponible con el ISBN escrito;
  en los libros de «Nueva edición», la búsqueda se lanza de nuevo con el texto escrito.
- Los guardados fallidos ya tienen test y su resultado no cambia: J11 y J35 en
  `newBook.test.js`; N12 y N13 en `newEdition.test.js`.

## Files to read

- `force-app/main/default/lwc/newBook/newBook.js` — lo cambia.
- `force-app/main/default/lwc/newBook/newBook.html` — qué se monta en cada estado.
- `force-app/main/default/lwc/newBook/__tests__/newBook.test.js` — lo cambia.
- `force-app/main/default/lwc/newEdition/newEdition.js` — lo cambia.
- `force-app/main/default/lwc/newEdition/newEdition.html` — qué se monta en cada estado.
- `force-app/main/default/lwc/newEdition/__tests__/newEdition.test.js` — lo cambia.
- `force-app/main/default/lwc/isbnLookup/isbnLookup.js` — lo cambia (búsqueda en curso al salir).
- `force-app/main/default/lwc/isbnLookup/__tests__/isbnLookup.test.js` — lo cambia.
- `force-app/main/default/lwc/addRecords/addRecords.js` — cómo se abren las dos pantallas.

## Work order

- `newBook` y `newEdition`: C1–C7.
- `isbnLookup`: C8. Su API pública no cambia.
- Detalle técnico para C6, que no se deduce de los archivos: la vuelta puede llegar como
  reconexión del componente o, si la página siguió viva, como un nuevo valor de
  `CurrentPageReference` (`lightning/navigation`) con `attributes.componentName` igual a
  `c__newBook` o `c__newEdition`. Que Lightning emita ese valor al volver a una página viva
  es `UNVERIFIED`: no se ha encontrado documentación que lo confirme ni hay navegador para
  probarlo. La recarga al limpiar es la red de seguridad si no llega.

### Jest — agente principal

- Los dos tests de pantalla sustituyen `lightning/navigation` por un mock sin
  `CurrentPageReference`; hay que añadírselo. El stub de `sfdx-lwc-jest` lo crea con
  `createTestWireAdapter` de `@salesforce/wire-service-jest-util`.
- Comando:
  `npx sfdx-lwc-jest -- force-app/main/default/lwc/newBook force-app/main/default/lwc/newEdition force-app/main/default/lwc/isbnLookup`

### Existing tests to adjust

- `newBook.test.js`, J14 («shows the initial values again when it is mounted again»):
  comprueba la regla antigua. Pasa a ser C5.
- `newEdition.test.js`, N5: monta un componente nuevo, así que sigue siendo válido.

### Expected red

Todos los tests nuevos fallan en su aserción.

## Definition of done

**Automatic checks (agent verifies, in order):**

- [ ] C1 — En cada pantalla, con todos los campos rellenos, incluido el ISBN de Google: al
      guardarse entero el libro (o la edición), navega a su ficha como hoy y el formulario
      queda limpio.
- [ ] C2 — En cada pantalla, con datos escritos: «Cancelar» va a la home como hoy y el
      formulario queda limpio.
- [ ] C3 — «Nuevo libro» guardado a medias: «Ir al libro» abre la ficha y deja el formulario
      «Nuevo libro» limpio, sin el aviso.
- [ ] C4 — «Corregir la edición»: guardar bien y «Cancelar» abren la ficha del libro y dejan
      el formulario «Nuevo libro» limpio.
- [ ] C5 — En cada pantalla, con datos escritos: si el mismo componente se desconecta y se
      vuelve a conectar sin haber creado ni cancelado, todo sigue como estaba y no se llama
      otra vez a `getFormData`.
- [ ] C6 — En cada pantalla, los desplegables se recargan al limpiar y otra vez al volver a
      la pantalla limpia, una sola vez por vuelta, llegue como reconexión, como referencia de
      página o como las dos. Un autor que `getFormData` devuelve solo en la última llamada
      aparece en «Nuevo libro». Una referencia de otra página no recarga nada, y volver a un
      formulario a medias tampoco.
- [ ] C7 — En cada pantalla, si el componente se desconecta antes de que responda
      `getFormData`, al reconectarse vuelve a cargar y muestra el formulario.
- [ ] C8 — `isbnLookup`: si se desconecta con una búsqueda en curso y se vuelve a conectar,
      conserva el ISBN escrito, el botón dice «Buscar» y está habilitado, y la respuesta
      antigua se descarta.
- [ ] Jest en verde con el comando de arriba, leída la salida entera.
- [ ] `scripts/gates/run-lint.sh` green.
- [ ] `scripts/gates/run-deploy.sh` green: deployed to `biblioteca` (sin Apex, sin tests de Apex).
- [ ] Gates pass with this task applied alone (no dependency on a later task).

## Out of scope for this task

- El control de etiquetas (tareas 03 y 04).
- Conservar un diálogo «Nuevo / Nueva» abierto al salir: tapa la pantalla entera.
- Apex.
