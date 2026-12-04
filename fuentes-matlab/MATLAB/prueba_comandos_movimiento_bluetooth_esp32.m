% Reemplaza 'ESP32Car' por el nombre de tu dispositivo Bluetooth
deviceName = 'ESP32Car';

% Buscar dispositivos Bluetooth disponibles
btDevices = bluetoothlist;

% Buscar el dispositivo por nombre
idx = find(strcmp({btDevices.Name}, deviceName), 1);
if isempty(idx)
    error('No se encontró el dispositivo Bluetooth con nombre %s.', deviceName);
end

% Crear objeto Bluetooth (clásico, puerto 1 usualmente)
bt = bluetooth(deviceName, 1);

% Esperar a que la conexión esté lista
pause(2);

% Función para enviar un comando al ESP32
function sendCmd(btObj, cmd)
    write(btObj, uint8(cmd), "uint8");
end

% Ejemplo: enviar 'W' para avanzar
sendCmd(bt, 'W');
pause(2); % espera 2 segundos

% Enviar 'S' para retroceder
sendCmd(bt, 'S');
pause(2);

% Enviar 'A' para girar a la izquierda
sendCmd(bt, 'A');
pause(2);

% Enviar 'D' para girar a la derecha
sendCmd(bt, 'D');
pause(2);

% Enviar cualquier otro carácter para detener (por ejemplo, 'X')
sendCmd(bt, 'X');

% Cerrar conexión
clear bt;
