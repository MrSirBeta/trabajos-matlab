% ---------------------------------------------------------------
% NAME: MARIA FERNANDA RODRIGUEZ MONTOYA CC 1037640091.
% ---------------------------------------------------------------

% EJERCICIOS RESUELTOS 

% -----------------------------------------------------------------------------------------
% Normas, unitarios y ángulos entre vectores
% 1) Dado u = [2;-1] y v = [-3;4], calcule: ||u||, ||v||, u·v, el ángulo entre u y v (en grados)
%    y el vector unitario en dirección de u.
% -------------------------------------------------------------------------------------------
% Propósito: conectar geometría con magnitudes físicas.
u = [2;-1];            % Vector en 2D (p.ej., desplazamiento/posición).
v = [-3; 4];           % Otro vector en 2D.
nu = norm(u);          % ||u||: longitud de u. (Por qué: mide magnitud)
nv = norm(v);          % ||v||: longitud de v.
u_hat = u/nu;          % Vector unitario en dirección de u (magnitud 1, útil para direcciones puras).
v_hat = v/nv;          % Vector unitario en dirección de v.
dot_uv = dot(u,v);     % Producto escalar (proyección de uno sobre otro, mide "alineación").

% Ángulo entre u y v:  dot(u,v) = ||u|| ||v|| cos(alpha) -> alpha = acos(dot/(||u|| ||v||))
alpha = acos( dot_uv/(nu*nv) );  % Resultado en radianes.

% Visualizar los resultados.
fprintf('Ejemplo 1: ||u||=%.3f, ||v||=%.3f, u·v=%.3f, ángulo(u,v)=%.3f rad (%.2f°)\n', ...
        nu, nv, dot_uv, alpha, rad2deg(alpha));

% --------------------------------------------------------------------------------------------------------------
% Suma vectorial para posición de un efector (2-DOF planar)
% 2) Con L1 = 1.2, L2 = 0.9, theta1 = 35°, theta2 = 50°:
%    - Calcule p_efector y grafique triángulos que muestren p1, p2 y p_efector.
% --------------------------------------------------------------------------------------------------------------
% Propósito: ver cómo la punta de un brazo 2D se obtiene sumando vectores eslabón.
L1 = 1.2; L2 = 0.9;            % Longitudes de eslabones (m): parámetros físicos de diseño.
theta1 = deg2rad(35);          % Ángulo de la articulación 1 (rad). Diseño: define orientación del 1er eslabón.
theta2 = deg2rad(50);         % Ángulo de la articulación 2 (rad) relativo al eslabón 1.

% Vector desde la base a junta 1 (conexión mecánica):
p1 = [L1*cos(theta1); L1*sin(theta1)];

% Vector desde la junta 1 hasta efector final (orientado por theta1 + theta2):
p2 = [L2*cos(theta1+theta2); L2*sin(theta1+theta2)];

% Posición del efector (suma vectorial):
p_efector = p1 + p2;
fprintf('Ejemplo 2: p_efector = [%.3f, %.3f]^T (m)\n', p_efector(1), p_efector(2));

% Graficar
figure; hold on; axis equal; grid on;
xlabel('X (m)');
ylabel('Y (m)');
title('Vectores p1, p2 y p_{efector} en el brazo 2D');

% Origen
plot(0,0,'ko','MarkerSize',8,'DisplayName','Base');

% Vector p1 (desde base a junta 1)
quiver(0,0,p1(1),p1(2),0,'r','LineWidth',2,'MaxHeadSize',0.5,'DisplayName','p1');

% Vector p2 (desde junta 1 a efector)
quiver(p1(1),p1(2),p2(1),p2(2),0,'b','LineWidth',2,'MaxHeadSize',0.5,'DisplayName','p2');

% Vector p_efector (desde base a efector)
quiver(0,0,p_efector(1),p_efector(2),0,'k--','LineWidth',2,'MaxHeadSize',0.5,'DisplayName','p_{efector}');

legend('Location','best');

% ----------------------------------------------------------------------------------------------
% Momento (torque) de una fuerza en 2D
% 3) Si r = [0.3; 0.7] m y F = [-2; 4] N, halle el torque y su sentido (ccw/cw) -> (counterclockwise/clockwise).
% -----------------------------------------------------------------------------------------------
% Propósito: ligar producto vectorial con física del par.
r = [0.3; 0.7];        % Punto de aplicación de la fuerza respecto al origen (m).
F = [-2; 4];        % Fuerza aplicada (N).

% Torque escalar respecto al origen (componente z de r × F):
tau = r(1)*F(2) - r(2)*F(1);
fprintf('Ejemplo 3: Torque (z) = %.3f N·m (signo = antihorario (ccw, counterclockwise))\n', tau);


