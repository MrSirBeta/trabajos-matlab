%MARIA FERNANDA RODRIGUEZ 
% SOLUCIÓN EXAM_PREVIEW



%  EJERCICIO 1 — PROYECCIÓN DE VECTORES (u sobre v)
%  =======================================================
% Enunciado:
%   Sean u = [3; 4] y v = [5; 0].
%   1) Calcula la proyección de u sobre v.
%   2) Interpreta el resultado geométricamente.
%

clc;
close all;
clear;

u=[3;4];
v=[5;0];
Prod_dot_uv=dot(u,v);

norm_v=norm(v)^2;
proyect_u_on_v=(Prod_dot_uv/norm_v)*v;

Perp_u=u-proyect_u_on_v;
Val_Ortogonal=dot(Perp_u,v);

fprintf('u=[%g,%g],v=[%g,%g]\n',u(1),u(2),v(1),v(2));
fprintf('Proyeccion v(u)=[%g;%g]\n',proyect_u_on_v(1),proyect_u_on_v(2));
fprintf('Perp_u=[%0.3f;%0.3f],Val_Ortogonal=%0.3e(aprox0>ortogonal)\n',Perp_u(1),Perp_u(2),Val_Ortogonal);

figure('Name','Proyeccion u sobre v','Color','w');
hold on;
grid on;
axis equal;
quiver(0,0,u(1),u(2),0,'k-','LineWidth',2);
plot([0 v(1)],[0 v(2)],'g-','LineWidth',2);
plot([0 proyect_u_on_v(1)],[0 proyect_u_on_v(2)],'b-','lineWidth',2)


% u ortogonal a v desde la proyecccion
quiver(proyect_u_on_v(1),proyect_u_on_v(2),Perp_u(1),Perp_u(2),0,'r-','LineWidth',2);
legend('u','v','Proyect_u_ v','u_{\perp}','Location','best');
xlabel('X');
ylabel('Y');
title('Proyeccion de u sobre v');

% Interpretación del resultado:
% “la proyección de u sobre v", es la sombra que deja u sobre la direccion
% de v. Adicional se puede formar un triangulo rectangulo,
% donde la hipotenusa es u, el cateto es la proyeccion y el otro cateto es el componente ortogonal.
