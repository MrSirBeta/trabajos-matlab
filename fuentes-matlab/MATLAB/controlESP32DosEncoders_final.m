function controlESP32DosEncoders_final
    velocidad = 128; % velocidad inicial

    try
        btSerial = bluetooth("ESP32 BT Car", 1);
        disp('Conectado a ESP32 via Bluetooth.');
    catch ME
        errordlg(['Error al conectar Bluetooth: ', ME.message]);
        return
    end

    fig = figure('Name', 'Control y Velocidad Angular vs Distancia Acumulada', ...
                 'Position', [600 300 700 500], ...
                 'KeyPressFcn', @keyPressFcn, ...
                 'KeyReleaseFcn', @keyReleaseFcn);

    uicontrol('Style', 'pushbutton', 'String', 'W (Adelante)', ...
              'Position', [150 450 80 30], 'Callback', @(~,~)sendCommand('w'));
    uicontrol('Style', 'pushbutton', 'String', 'A (Izquierda)', ...
              'Position', [240 450 80 30], 'Callback', @(~,~)sendCommand('a'));
    uicontrol('Style', 'pushbutton', 'String', 'S (Atrás)', ...
              'Position', [330 450 80 30], 'Callback', @(~,~)sendCommand('s'));
    uicontrol('Style', 'pushbutton', 'String', 'D (Derecha)', ...
              'Position', [420 450 80 30], 'Callback', @(~,~)sendCommand('d'));
    uicontrol('Style', 'pushbutton', 'String', 'F (Frenar)', ...
              'Position', [510 450 80 30], 'Callback', @(~,~)sendCommand('f'));

    sliderVel = uicontrol('Style', 'slider', 'Min', 0, 'Max', 255, 'Value', velocidad, ...
                          'Position', [150 410 300 25], 'Callback', @sliderCallback);
    hTextVel = uicontrol('Style', 'text', 'Position', [460 410 40 25], 'String', num2str(velocidad), ...
                         'FontSize', 10);

    ax1 = axes('Units','pixels','Position',[70 250 600 140]);
    hold(ax1, 'on'); grid(ax1, 'on');
    xlabel(ax1, 'Distancia Acumulada (cm)');
    ylabel(ax1, 'Velocidad Angular (rps)');
    title(ax1, 'Velocidad Angular Rueda Izquierda');
    plotVelDistIzq = plot(ax1, nan, nan, 'b-', 'LineWidth', 2);

    ax2 = axes('Units','pixels','Position',[70 50 600 140]);
    hold(ax2, 'on'); grid(ax2, 'on');
    xlabel(ax2, 'Distancia Acumulada (cm)');
    ylabel(ax2, 'Velocidad Angular (rps)');
    title(ax2, 'Velocidad Angular Rueda Derecha');
    plotVelDistDer = plot(ax2, nan, nan, 'r-', 'LineWidth', 2);

    data.btSerial = btSerial;
    data.velocidad = velocidad;
    data.hTextVel = hTextVel;

    data.tPrev = tic;
    data.pulsosPrevIzq = 0;
    data.pulsosPrevDer = 0;

    data.distanciaAcumIzq = [];
    data.distanciaAcumDer = [];

    data.velocidadAngularIzq = [];
    data.velocidadAngularDer = [];

    data.moviendose = false;
    data.plotVelDistIzq = plotVelDistIzq;
    data.plotVelDistDer = plotVelDistDer;
    data.ax1 = ax1;
    data.ax2 = ax2;

    guidata(fig, data);

    t = timer('ExecutionMode', 'fixedRate', 'Period', 0.2, ...
              'TimerFcn', @(~,~)leerDatosYGraficar(fig));
    start(t);

    function sendCommand(tecla)
        d = guidata(fig);
        if isempty(d.btSerial) || ~isvalid(d.btSerial)
            disp('Bluetooth no conectado');
            return;
        end
        if tecla == 'f'
            cmd = 'f0';
            d.moviendose = false;
        else
            cmd = [tecla, num2str(d.velocidad)];
            d.moviendose = true;
        end
        writeline(d.btSerial, cmd);
        guidata(fig, d);
    end

    function sliderCallback(src,~)
        d = guidata(fig);
        d.velocidad = round(src.Value);
        d.hTextVel.String = num2str(d.velocidad);
        guidata(fig, d);
    end

    function leerDatosYGraficar(figH)
        d = guidata(figH);
        if isempty(d.btSerial) || ~isvalid(d.btSerial)
            return;
        end

        if d.btSerial.NumBytesAvailable > 0
            line = readline(d.btSerial);
            disp(['Dato recibido: ', line]);
            tokens = regexp(line, 'DL([\d\.]+)DR([\d\.]+)', 'tokens');
            if ~isempty(tokens)
                vals = tokens{1};
                distIzq_actual = str2double(vals{1});
                distDer_actual = str2double(vals{2});

                tNow = toc(d.tPrev);
                dt = tNow;
                d.tPrev = tic;

                PulsosPorRevolucion = 20;
                Diametro_Rueda = 22;
                DistanciaPorPulso = (pi * Diametro_Rueda) / PulsosPorRevolucion;

                pulsosIzq = distIzq_actual / DistanciaPorPulso;
                pulsosDer = distDer_actual / DistanciaPorPulso;

                deltaPulsosIzq = pulsosIzq - d.pulsosPrevIzq;
                deltaPulsosDer = pulsosDer - d.pulsosPrevDer;

                velAngularIzq = deltaPulsosIzq / (dt * PulsosPorRevolucion);
                velAngularDer = deltaPulsosDer / (dt * PulsosPorRevolucion);

                % Mostrar todo lo requerido
                fprintf('Izq - Pulsos previos: %.2f | Pulsos actuales: %.2f\n', d.pulsosPrevIzq, pulsosIzq);
                fprintf('Izq - Distancia: %.2f cm | Velocidad angular: %.2f rps\n', distIzq_actual, velAngularIzq);
                fprintf('Der - Pulsos previos: %.2f | Pulsos actuales: %.2f\n', d.pulsosPrevDer, pulsosDer);
                fprintf('Der - Distancia: %.2f cm | Velocidad angular: %.2f rps\n\n', distDer_actual, velAngularDer);

                d.pulsosPrevIzq = pulsosIzq;
                d.pulsosPrevDer = pulsosDer;

                if d.moviendose
                    d.distanciaAcumIzq(end+1) = distIzq_actual;
                    d.distanciaAcumDer(end+1) = distDer_actual;

                    d.velocidadAngularIzq(end+1) = velAngularIzq;
                    d.velocidadAngularDer(end+1) = velAngularDer;

                    set(d.plotVelDistIzq, 'XData', d.distanciaAcumIzq, 'YData', d.velocidadAngularIzq);
                    d.ax1.XLim = [0 max(d.distanciaAcumIzq)+5];
                    d.ax1.YLim = [min(d.velocidadAngularIzq)-0.1 max(d.velocidadAngularIzq)+0.1];

                    set(d.plotVelDistDer, 'XData', d.distanciaAcumDer, 'YData', d.velocidadAngularDer);
                    d.ax2.XLim = [0 max(d.distanciaAcumDer)+5];
                    d.ax2.YLim = [min(d.velocidadAngularDer)-0.1 max(d.velocidadAngularDer)+0.1];
                end
            end
        end
        guidata(figH, d);
    end

    function keyPressFcn(~, event)
        switch lower(event.Key)
            case 'w', sendCommand('w');
            case 'a', sendCommand('a');
            case 's', sendCommand('s');
            case 'd', sendCommand('d');
            case 'f', sendCommand('f');
        end
    end

    function keyReleaseFcn(~, event)
        keys = {'w','a','s','d'};
        if any(strcmpi(event.Key, keys))
            sendCommand('f');
        end
    end
end


