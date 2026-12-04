%MARIA FERNANDA RODRIGUEZ 
% SOLUCIÓN EXAM_PREVIEW

%  EJERCICIO 2 — COMPOSICIÓN DE ROTACIONES EN 2D
%  =======================================================
% Enunciado:
%   1) Construye rotaciones de 45° y 30°.
%   2) Aplica primero 45° y luego 30° al punto p=[1;0].
%   3) Verifica que equivale a una única rotación de 75°.

clc;
close all;
clear;

% Punto inicial
p = [1;0];

% Ángulos en radianes
theta1 = deg2rad(45);

% Matrices de rotación
R1 = Rot2D(theta1);

% --- Rotaciones independientes ---
p_45 = R1 * p;   % Rotar 45° desde el punto inicial


% Ángulos en radianes
theta2 = deg2rad(30);

% Matrices de rotación
R2 = Rot2D(theta2);

p_30_45 = R2 * p_45;   % Rotar 30° desde el punto inicial


% Rotación equivalente de 75°
theta_total = deg2rad(75);
R_75 = Rot2D(theta_total);
p_75 = R_75 * p;

% Mostrar resultados
fprintf('Punto inicial        : (%.4f , %.4f)\n', p(1), p(2));
fprintf('Rotado 45°           : (%.4f , %.4f)\n', p_45(1), p_45(2));
fprintf('Rotado 30°           : (%.4f , %.4f)\n', p_30_45(1), p_30_45(2));
fprintf('Rotado 75°           : (%.4f , %.4f)\n', p_75(1), p_75(2));

% Graficar
figure; hold on; axis equal; grid on;
plot([0 p(1)], [0 p(2)], 'k-', 'LineWidth', 2, 'DisplayName','Punto inicial');
plot([0 p_45(1)], [0 p_45(2)], 'r-', 'LineWidth', 2, 'DisplayName','Rotado 45°');
plot([0 p_30_45(1)], [0 p_30_45(2)], 'g-', 'LineWidth', 2, 'DisplayName','Rotado 30°');
plot([0 p_75(1)], [0 p_75(2)], 'b--', 'LineWidth', 2, 'DisplayName','Rotado 75°');
legend show; xlabel('X'); ylabel('Y');
title('Rotaciones independientes en 2D');




function R = Rot2D(theta)
% Rot2D: matriz de rotación 2D activa (gira el vector) por ángulo theta (rad).
% Por qué se usa: formaliza la rotación como una transformación lineal ortonormal.
R = [cos(theta) -sin(theta); sin(theta) cos(theta)];
end
