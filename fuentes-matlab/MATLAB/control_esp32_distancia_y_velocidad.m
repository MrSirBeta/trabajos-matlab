function control_esp32_distancia_y_velocidad
    % Parámetros
    btName = 'ESP32 BT Car'; % Nombre Bluetooth ESP32
    btChannel = 1; % Canal Bluetooth, ajusta si es necesario
    
    velocidad = 150; % velocidad inicial [0-255]
    
    % Conexión Bluetooth
    bt = bluetooth(btName, btChannel);
    fopen(bt);
    
    % Crear figura principal
    fig = figure('Name', 'Control y Distancia ESP32', 'Position', [600 300 700 500], ...
                 'KeyPressFcn', @keyPressFcn, 'KeyReleaseFcn', @keyReleaseFcn, ...
                 'CloseRequestFcn', @closeFig);
    
    % Botones WASD y F para frenar
    uicontrol('Style', 'pushbutton', 'String', 'W (Adelante)', 'Position', [300 420 100 30], ...
              'Callback', @(~,~)sendCommand('w'));
    uicontrol('Style', 'pushbutton', 'String', 'A (Izquierda)', 'Position', [190 380 100 30], ...
              'Callback', @(~,~)sendCommand('a'));
    uicontrol('Style', 'pushbutton', 'String', 'S (Atrás)', 'Position', [300 380 100 30], ...
              'Callback', @(~,~)sendCommand('s'));
    uicontrol('Style', 'pushbutton', 'String', 'D (Derecha)', 'Position', [410 380 100 30], ...
              'Callback', @(~,~)sendCommand('d'));
    uicontrol('Style', 'pushbutton', 'String', 'F (Frenar)', 'Position', [300 340 100 30], ...
              'Callback', @(~,~)sendCommand('f'));
    
    % Slider velocidad
    sliderVel = uicontrol('Style', 'slider', 'Min', 0, 'Max', 255, 'Value', velocidad, ...
                          'Position', [200 300 300 20], 'Callback', @sliderCallback);
    hTextVel = uicontrol('Style', 'text', 'Position', [510 300 40 20], 'String', num2str(velocidad));
    
    % Preparar figuras para graficar distancia y velocidad angular
    figDist = figure('Name','Monitor de Distancia','NumberTitle','off');
    distLineIzq = animatedline('Color','b', 'DisplayName', 'Distancia Izq');
    distLineDer = animatedline('Color','r', 'DisplayName', 'Distancia Der');
    legend('show');
    xlabel('Tiempo (s)');
    ylabel('Distancia (cm)');
    grid on;
    hold on;
    
    figVel = figure('Name','Monitor de Velocidad Angular','NumberTitle','off');
    velLineIzq = animatedline('Color','g', 'DisplayName', 'Velocidad Izq');
    velLineDer = animatedline('Color','m', 'DisplayName', 'Velocidad Der');
    legend('show');
    xlabel('Tiempo (s)');
    ylabel('Velocidad Angular (rps)');
    grid on;
    hold on;
    
    startTime = tic;
    
    % Timer para lectura de datos Bluetooth (cada 0.1s)
    t = timer('ExecutionMode','fixedSpacing','Period',0.1,'TimerFcn',@timerCallback);
    start(t);
    
    % Variables accesibles para las funciones anidadas
    commandSpeed = velocidad;
    btDevice = bt;
    
    % Funciones anidadas para eventos
    function keyPressFcn(~, event)
        key = lower(event.Key);
        if any(strcmp(key, {'w','a','s','d','f'}))
            sendCommand(key);
        end
    end

    function keyReleaseFcn(~, event)
        % Al soltar la tecla, opcional: podrías enviar frenar o nada
    end

    function sliderCallback(src,~)
        commandSpeed = round(src.Value);
        set(hTextVel, 'String', num2str(commandSpeed));
    end

    function sendCommand(cmd)
        % Enviar comando con velocidad actual
        if cmd ~= 'f'  % frenado no lleva velocidad
            cmdToSend = sprintf('%c%d\n', cmd, commandSpeed);
        else
            cmdToSend = 'f0\n'; % frenar sin velocidad
        end
        fprintf(btDevice, cmdToSend);
        fprintf('Enviado: %s', cmdToSend);
    end

    function timerCallback(~,~)
        if btDevice.BytesAvailable > 0
            data = fscanf(btDevice);
            % Esperamos formato:
            % PLxxxCLxxxDLxx.xxWLxx.xxPRxxxCRxxxDRxx.xxWRxx.xx
            
            expr = 'PL(\d+)CL(\d+)DL([\d\.]+)WL([\d\.]+)PR(\d+)CR(\d+)DR([\d\.]+)WR([\d\.]+)';
            tokens = regexp(data, expr, 'tokens');
            if ~isempty(tokens)
                vals = tokens{1};
                PL = str2double(vals{1});
                CL = str2double(vals{2});
                DL = str2double(vals{3});
                WL = str2double(vals{4});
                PR = str2double(vals{5});
                CR = str2double(vals{6});
                DR = str2double(vals{7});
                WR = str2double(vals{8});

                elapsed = toc(startTime);

                % Mostrar en consola
                fprintf('Tiempo: %.2fs | PL:%d CL:%d DL:%.2f WL:%.2f | PR:%d CR:%d DR:%.2f WR:%.2f\n', ...
                    elapsed, PL, CL, DL, WL, PR, CR, DR, WR);

                % Graficar distancia
                figure(figDist);
                addpoints(distLineIzq, elapsed, DL);
                addpoints(distLineDer, elapsed, DR);
                drawnow limitrate;

                % Graficar velocidad angular
                figure(figVel);
                addpoints(velLineIzq, elapsed, WL);
                addpoints(velLineDer, elapsed, WR);
                drawnow limitrate;
            end
        end
    end

    function closeFig(~,~)
        % Parar timer y cerrar conexión Bluetooth
        stop(t);
        delete(t);
        fclose(btDevice);
        delete(btDevice);
        clear btDevice;
        delete(gcf);
    end

end
