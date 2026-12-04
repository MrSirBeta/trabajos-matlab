%**************************
% Ejercicio_1: Robot con  Grado de Libertad (1-DOF)
% Simulación y visualización de un robot simple
% Objetivo: Comprender los conceptos básicos de cinemática directa,
% visualizando un brazo robótico con una única articulación rotacional.
% Funcionamiento teórico
% La posición del extremo de un brazo de longitud L, rotando un ángulo
% theta
% X = L*cos(theta)
% Y = L*sen(theta)
% Simulación en Matlab
clc;
clear; % limpia space
close all; % limpia graficas abiertas
% Paramétros del robot
L=1; % longitud del brazo en metros
% Definimos el rango de movimiento de la articulación
theta=linspace(-pi,pi,200); %funcion para generar vectores en donde puedo determinar el inicio fin y puntos a graficar,
                           % genera 200 valores equidistantes entre -pi y pi
                           % angulo en radianes 
% Calcular la posición del extremo del brazo para cada valor de theta
x=L*cos(theta)
y=L*sin(theta)
% Algoritmo para la visualización de la trayectoria del extremo del brazo
figure;  % creamos una nueva figura
plot(x,y,'b','LineWidth',2); % Dibuja la trayectoria circular
axis equal; % se usa para evitar que la grafica se deforme, escala igual en ambos ejes para que el circulo no se deforme
grid on;
xlabel('X(m)');
ylabel('Y(m)');
title('Trayectoria del extremo del robot de 1-DOF');
%visualización dinámica del movimiento del brazo
figure;  % crea la figura para ver la animación
for i=1:20:length(theta) % itera cada 20 valores de theta para hacer la animación
                        % más rápida
 clf                    % limpia la figura antes de cada actualización
plot([0,x(i)],[0,y(i)],'r-o','LineWidth',2,'MarkerSize',6);
axis equal
xlim([-L,L]);
ylim([-L,L]);    % limites en x y y para definir la longitud del brazo en la animación
title(['Robot de 1 - DOF - \theta =' num2str(rad2deg(theta(i)),'%0.1f') '°'])
pause(0.05);
end
 
