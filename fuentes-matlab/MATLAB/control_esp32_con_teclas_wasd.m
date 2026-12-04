function control_esp32_con_teclas_wasd
    % Inicializar velocidad por defecto
    velocidad = 128;

    % Intentar conectar al dispositivo Bluetooth
    try
        btSerial = bluetooth("ESP32 BT Car", 1); % Nombre y canal según bluetoothlist
        disp('Puerto Bluetooth abierto correctamente.');
    catch ME
        errordlg(['No se pudo conectar al dispositivo Bluetooth: ', ME.message]);
        return
    end

    % Crear figura principal
    fig = figure('Name','Control ESP32 via Bluetooth','Position',[600 300 320 200], ...
        'KeyPressFcn', @keyPressFcn, 'KeyReleaseFcn', @keyReleaseFcn);

    % Crear botones y guardar handles para acceso posterior
    btnW = uicontrol('Style','pushbutton','String','W (Adelante)',...
        'Position',[100 140 100 30],'Callback',@(src,event)sendCommand('w'));
    btnA = uicontrol('Style','pushbutton','String','A (Izquierda)',...
        'Position',[10 90 100 30],'Callback',@(src,event)sendCommand('a'));
    btnS = uicontrol('Style','pushbutton','String','S (Atrás)',...
        'Position',[100 90 100 30],'Callback',@(src,event)sendCommand('s'));
    btnD = uicontrol('Style','pushbutton','String','D (Derecha)',...
        'Position',[190 90 100 30],'Callback',@(src,event)sendCommand('d'));

    % Slider para controlar velocidad
    sliderVel = uicontrol('Style','slider','Min',0,'Max',255,'Value',velocidad,...
        'Position',[50 10 200 20],'Callback',@sliderCallback);

    % Texto que muestra el valor actual del slider
    hText = uicontrol('Style','text','Position',[260 10 30 20],'String',num2str(velocidad));

    % Guardar datos en guidata para compartir entre callbacks
    data.btSerial = btSerial;
    data.velocidad = velocidad;
    data.hText = hText;
    data.btnW = btnW;
    data.btnA = btnA;
    data.btnS = btnS;
    data.btnD = btnD;
    guidata(fig, data);

    % Asignar función para cerrar la figura y liberar recursos
    fig.CloseRequestFcn = @(src, ~) closeFcn(src);

    % --- Funciones internas ---

    % Enviar comando Bluetooth con letra y velocidad actual
    function sendCommand(tecla)
        data = guidata(fig);
        if isempty(data.btSerial) || ~isvalid(data.btSerial)
            disp('Puerto Bluetooth no abierto o inválido');
            return
        end
        if tecla == 'f'
            cmdFull = 'f0'; % Frenar con velocidad 0
        else
            cmdFull = [tecla, num2str(data.velocidad)];
        end
        writeline(data.btSerial, cmdFull);
        disp(['Enviado: ', cmdFull]);
    end

    % Actualizar velocidad cuando se mueve el slider
    function sliderCallback(src, ~)
        data = guidata(fig);
        data.velocidad = round(src.Value);
        set(data.hText, 'String', num2str(data.velocidad));
        guidata(fig, data);
    end

    % Detectar tecla presionada para cambiar color botón y enviar comando de movimiento
    function keyPressFcn(~, event)
        data = guidata(fig);
        switch lower(event.Key)
            case 'w'
                set(data.btnW, 'BackgroundColor', [0.4 1 0.4]); % verde claro
                sendCommand('w');
            case 'a'
                set(data.btnA, 'BackgroundColor', [0.4 1 0.4]);
                sendCommand('a');
            case 's'
                set(data.btnS, 'BackgroundColor', [0.4 1 0.4]);
                sendCommand('s');
            case 'd'
                set(data.btnD, 'BackgroundColor', [0.4 1 0.4]);
                sendCommand('d');
        end
    end

    % Detectar tecla liberada para restaurar color original y enviar comando de freno
    function keyReleaseFcn(~, event)
        data = guidata(fig);
        defaultColor = get(0,'defaultUicontrolBackgroundColor');
        switch lower(event.Key)
            case 'w'
                set(data.btnW, 'BackgroundColor', defaultColor);
                sendCommand('f'); % Comando para frenar/parar
            case 'a'
                set(data.btnA, 'BackgroundColor', defaultColor);
                sendCommand('f');
            case 's'
                set(data.btnS, 'BackgroundColor', defaultColor);
                sendCommand('f');
            case 'd'
                set(data.btnD, 'BackgroundColor', defaultColor);
                sendCommand('f');
        end
    end

    % Función para cerrar la figura y liberar puerto Bluetooth
    function closeFcn(src)
        data = guidata(src);
        if isfield(data, 'btSerial') && ~isempty(data.btSerial) && isvalid(data.btSerial)
            delete(data.btSerial);
            disp('Puerto Bluetooth cerrado.');
        end
        delete(src);
    end

end
