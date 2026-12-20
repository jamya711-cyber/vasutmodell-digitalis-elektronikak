# RIVAROSSI HR-2784 diesel vontató dekódere

Szükség volt egy ilyen mozgatóra a fordító-koronghoz. Nomeg a kihívás a kicsiny hely miatt!

## Főbb műszaki adatok
* **Tápfeszültség:** pl. 14-16V DCC sínjel
* **Mikrokontroller:** PIC12F1840
* **Kimenetek száma:** 2 motor + 2 világitás
* **Bemenetek száma:** 1 BEMF + 1 DCC-parancs
* **Szoftver verzió:** v2.0  (a v1.0 2db FDC6333C-vel készült, de meghibásodott, akkoriban új nem volt kapható)

## Működési leírás
PWM-es motor-meghajtást biztosit. A sebesség/terhelés szabályozása PDFF-alapon történik a BEMF felhasználásával.
A bal és jobb lámpák fényerői külön vezéreltek, így valódi DITCH-effektre képes.

## Fájlok a mappában
* `RIVAROSSI__kapcsolás.pdf` – A teljes kapcsolási rajz és alkatrészlista
* `RIVAROSSI__.sch`
* `RIVAROSSI__.brd`
* `__1840-16M_44usec-IRQs_EMFctrl_SVC_SHTwoM_MozVez__SOGLIAdizel.asm` – A mikrokontroller kommentezett forráskódja
* `__1840-16M_44usec-IRQs_EMFctrl_SVC_SHTwoM_MozVez__SOGLIAdizel.hex`
* `RIVAROSSI__CV-jei.docx`

## Fotók és videó
* Az elkészült panel képei a `kepek/` mappában találhatók.
* **Működés közbeni videó:** https://youtu.be/8fRmPnenxhY

## Licenc / Felhasználás
Szabadon utánépíthető és módosítható oktatási és hobbi célokra, a forrás megjelölésével.
