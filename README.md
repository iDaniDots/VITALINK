# VITALINK

Aplicación móvil desarrollada en **Flutter** para la capacitación interactiva en primeros auxilios (**RCP** y **esguinces de tobillo**). Se conecta vía **Bluetooth Low Energy (BLE)** con un simulador físico equipado con sensores de presión y flexión para evaluar la técnica del usuario en tiempo real.

## ✨ Funcionalidades principales
* **Práctica guiada interactiva:** Módulos paso a paso con ilustraciones y retroalimentación en tiempo real para maniobras de RCP y vendaje de tobillo.
* **Conexión BLE con hardware:** Lectura, validación y procesamiento de tramas de sensores de fuerza y flexión desde un microcontrolador.
* **Gestión de cuentas y progreso:** Autenticación mediante **Firebase Authentication** (correo y Google) y seguimiento del avance por usuario.
* **Pruebas unitarias:** Cobertura de pruebas en `test/` para la lógica de comunicación BLE, validación de paquetes, cuentas y flujo de práctica.

## 🛠️ Tecnologías utilizadas
* **Frontend móvil:** Flutter & Dart
* **Comunicación:** Bluetooth Low Energy (BLE)
* **Backend / Auth:** Firebase Authentication
* **Pruebas:** `flutter_test`

## 🚀 Ejecución local

1. Clona el repositorio:
   ```bash
   git clone [https://github.com/iDaniDots/VITALINK.git](https://github.com/iDaniDots/VITALINK.git)
   cd VITALINK
