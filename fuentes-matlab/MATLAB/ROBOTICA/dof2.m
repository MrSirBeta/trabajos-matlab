% ejercicio 2
% objetivo: visualizar el espacio de trabajo (alcance total del extremo del
% brazo) y simular dinámicamente el movimiento de un robot con dos
% articulaciones rotacionales
clc;
clear;
close all;
% --------------------
% Parametros fisicos del robot
% --------------------
L1=1; % Longitud del primer eslabón del brazo, unidad en metros
     % Representación de la distancia desde la base hasta la primera
     % articulación [el hombro]
L2=0.7; % Longitud del segundo eslabon del brazo [unidad en metros].
       % Representa la distancia desde la primera articulacion hasta el
       % extremo del brazo [La Muñeca]
% -----------------------------
% Definición del rango de movimiento angular
% ------------------------------
% Definimos 100 valores equidistantes para el angulo Theta_1 que rota el
% primer eslabon respectro al eje horizontal (base fija)
Theta_1=linspace(-pi,pi,100);
% Definimos 100 valores equidistantes para el angulo Theta_2 que rota el
% segundo eslabon respectro primer eslabón
Theta_2=linspace(-pi,pi,100);
% ------------------------------
% Ahora debemos crear una malla de combinaciones angulares
% Se genera dos matrices: TH_1 y TH_2 que representan todas las
% combinaciones posibles de Theta_1 y Theta_2, cada punto en estas matrices representan una configuración del robot.
[TH_1,TH_2]=meshgrid(Theta_1,Theta_2);
% --------------------------------
% Ahora establecemos las cinemática directa, osea el cálculo de posiciones
% (X,Y)
% Se calcula la coordenada X del final del primer eslabón (codo), usando la
% fórmula
x1=L1*cos(TH_1);
% -----------------------------------
% Se calcula la coordenada Y del final del primer eslabón (codo), usando la
% fórmula
y1=L1*sin(TH_1);
% ------------------------------------
% Se calcula la coordenada X del extremo del brazo (Muñeca), aplicando la
% suma de angulos para obtener la orientación absoluta del segundo eslabón.
x2=x1+L2*cos(TH_1+TH_2);
% -------------------------------------
% Se calcula la coordenada Y del extremo del brazo (muñeca)
y2=y1+L2*sin(TH_1+TH_2);
% ------------------------------------
%
% Ahora inicializamos los vectores para la trayectoria real recorrida
% Vector vacio para almacenar ls coordenadas X del punto final durante la animación
Trayectoria_X=[];
% Vector vacio para almacenar ls coordenadas Y del punto final durante la animación
Trayectoria_Y=[];
% Ahora vamos a crear la figura usando el comando subplot
figure;
reach=L1+L2;
% Animación del movimiento del robot
% Primero se recorren las combinaciones de angulos Theta_1 y Theta_2 para visualizar el movimiento del brazo
for i=1:1:length(Theta_1) % El ciclo itera cada décimo valor de Theta_1
   for j=1:1:length(Theta_2) % El ciclo itera sobre cada décimo valor de Theta_2
       x1_i=L1*cos(Theta_1(i)); % Coordenada X del codo en esta iteración
       y1_i=L1*sin(Theta_1(i)); % Coordenada Y del codo en esta iteración
      
       x2_i=x1_i+L2*cos(Theta_1(i)+Theta_2(j)); %Coordenada X del extremo del brazo (Muñeca)
       y2_i=y1_i+L2*sin(Theta_1(i)+Theta_2(j)); %Coordenada Y del extremo del brazo (Muñeca)
       % Ahora podemos guardar la trayectoria del extremo del brazo
       Trayectoria_X(end+1)=x2_i; % Añadimos el valor actual de x2_i al vector Trayectoria_X
       Trayectoria_Y(end+1)=y2_i; % Añadimos el valor actual de y2_i al vector Trayectoria_Y
       % Generamos el subplot_1: espacio de trabajo completo
       subplot(1,2,1);
       % Dibuja todos los puntos posible s que puedan alcanzar el extremo
       % del brazo usando los calculos previos con toda la malla angular
       plot(x2,y2,'.','Color',[0.1,0.8,0.9],'MarkerSize',2);
       axis equal;
       grid on;
       title('Espacio de trabajo del extremo');
       xlabel('X(m)');
       ylabel('Y(m)');
       %Generamos el subplot_2: animación dinamica del robot
       subplot(1,2,2);
       cla; %limpia el contenido del subplot antes de cada frame
       hold on;
       % Dibuja el primer eslabón desde el codo hasta el c
       plot([0,x1_i],[0,y1_i],'r-o','LineWidth',2);
       % Dibuja el segundo eslabon desde el codo hasta la muñeca (extremo)
       plot([x1_i,x2_i],[y1_i,y2_i],'g-o','LineWidth',2);
       % Dibuja la trayectoria ue se ha recorrido
     
       plot(Trayectoria_X,Trayectoria_Y,'b--');
      
       % Dibuja un punto negro en el extremo
       plot(x2_i,y2_i,'ko','MarkerSize',6,'MarkerFaceColor','k');
       % Se genera el ajuste visual del subplot
       axis equal;
       xlim([-reach reach]); % Limite horizontal del gráfico según el alcance total
       ylim([-reach reach]);  % Limite vertical del gráfico según el alcance total
       grid on;
       title(['Animación de \theta_1= ', num2str(rad2deg(Theta_1(i)),'%0.1f'),'°','\theta_2=',num2str(rad2deg(Theta_2(j)),'%0.1f'),'°']);
       hold off;
       pause(0.01);
   end
end
