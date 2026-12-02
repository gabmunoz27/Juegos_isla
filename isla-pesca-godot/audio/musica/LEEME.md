# Banda sonora del puerto

Copias de los tres temas de `musica/` (en la raíz del proyecto), los mismos que usaba Loch Morag. Aquí se han renombrado en español:

| Archivo | Original |
|---|---|
| `marea_de_la_manana.mp3` | `Tide_of_Morning.mp3` |
| `ultima_brasa.mp3` | `Last_Ember_of_the_City.mp3` |
| `donde_descansa_la_luna.mp3` | `Where_the_Moonlight_Rests.mp3` |

Los reproduce `scripts/musica.gd`, que crea `main.gd` al arrancar. Funciona así:

- **Rotación:** los temas rotan al azar sin repetir el anterior.
- **Pausas:** entre un tema y otro hay un silencio de 40 a 90 s.
- **Fundidos:** cada tema entra y sale con un fundido de 3 s.
- **Volumen:** suena a −14 dB y baja 9 dB más mientras el jugador espera la picada o la tiene encima.

Todo se ajusta en las variables exportadas del script.
