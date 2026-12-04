function control_esp32_wasd_con_distancia
    velocidad = 128;
    try
        btSerial = bluetooth("ESP32 BT Car", 1);
        disp('Conectado');
    catch ME
        errordlg(['Error conexión: ', ME.message]);
        return
    end

    fig = figure('Name','Control BT con Distancia','Position',[500 300 400 300], ...
        'KeyPressFcn', @keyPressFcn, 'KeyReleaseFcn', @keyReleaseFcn, ...
        'CloseRequestFcn', @(src,~)closeFcn(src));

    % Controles
    uicontrol('Style','pushbutton','String','W (Adelante)', 'Position',[150 200 100 30],'Callback',@(s,e)sendCommand('w'));
    uicontrol('Style','pushbutton','String','A (Izquierda)', 'Position',[50 150 100 30],'Callback',@(s,e)sendCommand('a'));
    uicontrol('Style','pushbutton','String','S (Atrás)', 'Position',[150 150 100 30],'Callback',@(s,e)sendCommand('s'));
    uicontrol('Style','pushbutton','String','D (Derecha)', 'Position',[250 150 100 30],'Callback',@(s,e)sendCommand('d'));

    sliderVel = uicontrol('Style','slider','Min',0,'Max',255,'Value',velocidad,'Position',[100 50 200 20],'Callback',@sliderCallback);
    hText = uicontrol('Style','text','Position',[310 50 50 20],'String',num2str(velocidad));

    % Gráfico de distancia
    ax = axes('Parent',fig,'Position',[0.1 0.1 0.8 0.3]);
    distanciaData = [];
    tiempoData = [];
    plotHandle = plot(ax, tiempoData, distanciaData);
    xlabel(ax, 'Tiempo (s)');
    ylabel(ax, 'Distancia (cm)');
    grid on;

    tStart = tic;

    data.btSerial = btSerial;
    data.velocidad = velocidad;
    data.hText = hText;
    data.plotHandle = plotHandle;
    data.distanciaData = distanciaData;
    data.tiempoData = tiempoData;
    data.tStart = tStart;
    guidata(fig, data);

    % Temporizador para recibir distancia cada 0.5 s
    timerObj = timer('ExecutionMode','fixedRate','Period',0.5,'TimerFcn',@(~,~)leerDistancia(fig));
    start(timerObj);
    data.timerObj = timerObj;
    guidata(fig, data);

    % FUNCIONES
    function sendCommand(tecla)
        data = guidata(fig);
        if tecla == 'f'
            cmd = 'f0';
        else
            cmd = [tecla, num2str(data.velocidad)];
        end
        writeline(data.btSerial, cmd);
        disp(['Enviado: ', cmd]);
    end

    function sliderCallback(src, ~)
        data = guidata(fig);
        data.velocidad = round(src.Value);
        set(data.hText, 'String', num2str(data.velocidad));
        guidata(fig, data);
    end

    function keyPressFcn(~, event)
        sendCommand(event.Key(1));
    end

    function keyReleaseFcn(~, event)
        sendCommand('f');
    end

    function leerDistancia(figHandle)
        data = guidata(figHandle);
        while data.btSerial.NumBytesAvailable > 0
            linea = readline(data.btSerial);
            if startsWith(linea, "D")
                distancia = str2double(extractAfter(linea, "D"));
                t = toc(data.tStart);
                data.distanciaData(end+1) = distancia;
                data.tiempoData(end+1) = t;
                set(data.plotHandle, 'XData', data.tiempoData, 'YData', cumsum(data.distanciaData));
                guidata(figHandle, data);
            end
        end
    end

    function closeFcn(src)
        data = guidata(src);
        if isvalid(data.btSerial)
            delete(data.btSerial);
        end
        stop(data.timerObj);
        delete(data.timerObj);
        delete(src);
        disp("Recursos liberados.");
    end
end
