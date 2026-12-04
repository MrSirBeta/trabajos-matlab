% vector cartesiano [2 3 5], pasar a coordenadas cilindricas y esfericas

% Vector en cartesianas
x = 2; y = 3; z = 5;

% --- Coordenadas cilíndricas ---
r_c = sqrt(x^2 + y^2);      % r
theta = atan2(y, x);        % θ (rad)
z_c = z;                    % z

% --- Coordenadas esféricas ---
r_s = sqrt(x^2 + y^2 + z^2); % r
theta_s = atan2(y, x);       % θ (mismo azimut que en cilíndricas)
phi = acos(z / r_s);         % φ (ángulo polar desde +z)

% Mostrar en radianes y grados
fprintf('Cilíndricas: r = %.6f, θ = %.6f rad (%.6f°), z = %g\n',r_c, theta, rad2deg(theta), z_c);
fprintf('Esféricas:  r = %.6f, θ = %.6f rad (%.6f°), φ = %.6f rad (%.6f°)\n',r_s, theta_s, rad2deg(theta_s),phi,rad2deg(phi));
