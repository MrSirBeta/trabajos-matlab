function controlESP32DosEncoders
    velocidad = 128; % velocidad inicial

    try
        btSerial = bluetooth("ESP32 BT Car", 1);
        disp('Conectado a ESP32 via Bluetooth.');
    catch ME
        errordlg(['Error al conectar Bluetooth: ', ME.message]);
        return
    end

    fig = figure('Name', 'Control y Distancia ESP32', 'Position', [600 300 600 400], ...
                 'KeyPressFcn', @keyPressFcn, 'KeyReleaseFcn', @keyReleaseFcn);

    % Botones WASD
    btnW = uicontrol('Style', 'pushbutton', 'String', 'W (Adelante)', ...
                     'Position', [250 320 100 30], 'Callback', @(~,~)sendCommand('w'));
    btnA = uicontrol('Style', 'pushbutton', 'String', 'A (Izquierda)', ...
                     'Position', [140 280 100 30], 'Callback', @(~,~)sendCommand('a'));
    btnS = uicontrol('Style', 'pushbutton', 'String', 'S (Atrás)', ...
                     'Position', [250 280 100 30], 'Callback', @(~,~)sendCommand('s'));
    btnD = uicontrol('Style', 'pushbutton', 'String', 'D (Derecha)', ...
                     'Position', [360 280 100 30], 'Callback', @(~,~)sendCommand('d'));

    % Botón para frenar
    btnF = uicontrol('Style', 'pushbutton', 'String', 'F (Frenar)', ...
                     'Position', [250 240 100 30], 'Callback', @(~,~)sendCommand('f'));

    % Slider velocidad
    sliderVel = uicontrol('Style', 'slider', 'Min', 0, 'Max', 255, 'Value', velocidad, ...
                          'Position', [150 200 300 20], 'Callback', @sliderCallback);

    hTextVel = uicontrol('Style', 'text', 'Position', [460 200 40 20], 'String', num2str(velocidad));

    % Gráfico de distancia
    ax = axes('Units', 'pixels', 'Position', [50 50 500 130]);
    hold(ax, 'on');
    grid(ax, 'on');
    xlabel(ax, 'Tiempo (s)');
    ylabel(ax, 'Distancia (cm)');
    title(ax, 'Distancia ruedas Izquierda y Derecha');
    legend(ax, {'Izquierda', 'Derecha'});

    % Inicializar datos
    data.btSerial = btSerial;
    data.velocidad = velocidad;
    data.hTextVel = hTextVel;
    data.btnW = btnW;
    data.btnA = btnA;
    data.btnS = btnS;
    data.btnD = btnD;
    data.btnF = btnF;

    data.tiempoData = [];
    data.distanciaIzq = [];
    data.distanciaDer = [];
    data.enMovimiento = false; % bandera movimiento

    data.tStart = tic;

    % Crear plots vacíos
    data.plotIzq = plot(ax, nan, nan, 'b-', 'LineWidth', 2);
    data.plotDer = plot(ax, nan, nan, 'r-', 'LineWidth', 2);

    guidata(fig, data);

    % Timer para lectura continua y actualización gráfica
    t = timer('ExecutionMode', 'fixedRate', 'Period', 0.2, ...
              'TimerFcn', @(~,~)leerDatosYGraficar(fig));
    start(t);

    % --- Funciones internas ---

    function sendCommand(tecla)
        d = guidata(fig);
        if isempty(d.btSerial) || ~isvalid(d.btSerial)
            disp('Bluetooth no conectado');
            return;
        end
        if tecla == 'f'
            cmd = 'f0';
            d.enMovimiento = false; % robot detenido
        else
            cmd = [tecla, num2str(d.velocidad)];
            d.enMovimiento = true; % robot en movimiento
        end
        writeline(d.btSerial, cmd);
        disp(['Enviado: ', cmd]);
        guidata(fig, d);
    end

    function sliderCallback(src, ~)
        d = guidata(fig);
        d.velocidad = round(src.Value);
        set(d.hTextVel, 'String', num2str(d.velocidad));
        guidata(fig, d);
    end

    function leerDatosYGraficar(figHandle)
        d = guidata(figHandle);
        if d.enMovimiento && d.btSerial.NumBytesAvailable > 0
            try
                linea = readline(d.btSerial);
                tokens = regexp(linea, 'DL([0-9.]+)DR([0-9.]+)', 'tokens');
                if ~isempty(tokens)
                    valores = str2double(tokens{1});
                    tNow = toc(d.tStart);
                    d.tiempoData(end+1) = tNow;
                    d.distanciaIzq(end+1) = valores(1);
                    d.distanciaDer(end+1) = valores(2);
                    set(d.plotIzq, 'XData', d.tiempoData, 'YData', d.distanciaIzq);
                    set(d.plotDer, 'XData', d.tiempoData, 'YData', d.distanciaDer);
                    drawnow limitrate;
                    guidata(figHandle, d);
                end
            catch e
                disp(['Error lectura: ', e.message]);
            end
        end
    end

    function keyPressFcn(~, event)
        switch lower(event.Key)
            case 'w'
                sendCommand('w');
            case 'a'
                sendCommand('a');
            case 's'
                sendCommand('s');
            case 'd'
                sendCommand('d');
            case 'f'
                sendCommand('f');
        end
    end

    function keyReleaseFcn(~, event)
        % Opcional: detener al soltar tecla (si quieres)
        % Por ahora no hace nada
    end

    % Parar timer y cerrar Bluetooth al cerrar la figura
    fig.CloseRequestFcn = @(~,~)cleanup(t, fig);

    function cleanup(timerObj, figHandle)
        stop(timerObj);
        delete(timerObj);
        d = guidata(figHandle);
        if ~isempty(d.btSerial) && isvalid(d.btSerial)
            clear d.btSerial;
        end
        delete(figHandle);
    end
end
