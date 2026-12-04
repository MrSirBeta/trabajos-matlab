% Ejercicios:
% ------------------------------------------------------------------------------------------------
% 1) Convierta 15°, 45°, 135°, -30° a radianes y verifique sin/cos.
% 2) Rota el triángulo con vértices (0,0), (1,0), (1,1) por θ=30°, 90°, y dibuje ambos.
% 3) Comprueba para θ=20° que R(θ)*R(-θ) = I y que det(R(θ))=+1.
clc; clear; close;
%1.
degrees = [15,45,135,-30]; %Conjunto de ángulos en grados 
rads = deg2rad(degrees); %Conversión a radianes 
for i = 1:numel(rads) %Recorremos cada ángulo para imprimir los valores
                                  %Trigonométricos
    Sen = sin(rads(i)); %El seno de la medida ángular (en radianes)
    Cos= cos(rads(i)); %El coseno de la medida ángular (en radianes)
    fprintf('deg = %6.1f -> rad = %8.5f  | sin = %0.5f , cos = %0.5f\n',...
        degrees(i),rads(i),Sen,Cos);
end
% 2. 
V = [0 1 1; %Fila x de los vértices (matriz 2 xN para operar con R*V)  
    0 0 1];    %Fila y de los vértices
%Rotación en radianes
Theta_1 = deg2rad(30); 
Theta_2 = deg2rad(90);
%----------------------------------------------------------------------------
%Se construye las matrices de rotación 2D
Rot_Theta_1 = Rot2D(Theta_1);
Rot_Theta_2 = Rot2D(Theta_2);
%----------------------------------------------------------------------------
V_Theta_1 = Rot_Theta_1*V; %Se aplica rotación de 30° a todos los 
                                                %vértices o sea producto matricial
V_Theta_2 = Rot_Theta_2*V; %Se aplica rotación de 90°
%----------------------------------------------------------------------------------
figure('Name','Triángulo rotado','Color','w');
hold on;
grid on;
axis equal;
patch(V(1,[1 2 3 1]),V(2,[1 2 3 1]),[0.8 0.8 0.8],'FaceAlpha',0.3,'EdgeColor',...
    'k','LineWidth',1.5);
patch(V_Theta_1(1,[1 2 3 1]),V_Theta_1(2,[1 2 3 1]),[0.8 0.8 0.8],...
    'FaceAlpha',0.2,'EdgeColor','b','LineWidth',1.5); %Rota 30°
patch(V_Theta_2(1,[1 2 3 1]),V_Theta_2(2,[1 2 3 1]),[0.8 0.8 0.8],...
    'FaceAlpha',0.2,'EdgeColor','r','LineWidth',1.5); %Rota 90°
title('Rotación del Triángulo en un rango de ángulos');
legend('Triángulo Original','Rotado 30°','Rotado 90°','Location','NorthEastOutside');
xlabel('X');
ylabel('Y');
%---------------------------------------------------------------------------------
%Propiedades de ortonormalidad o sea rotación pura sin escala
Theta = deg2rad(20); %Convertimos 20° a radianes
Rot = Rot2D(Theta); %Rotación por +θ
Rot_Inversa  = Rot2D(-Theta); %Rotación -θ, o sea la inversa esperada
I = eye(2);                                 %Matriz identidad de 2x2 para comparar
%Norma de Frobenius  como medida de error global, esta deberia ser ~ 0 
%numéricamente
Error_Identidad = norm(Rot*Rot_Inversa - I,"fro"); 
%----------------------------------------------------------------------------------
det_Rot = det(Rot);    %Determinante de R --> + 1, para rotacionmes puras
%------------------------------------------------------------------------------------------
fprintf('\n ||R(θ)*R(-θ) - I|| _ Error Identidad = %0.2e, det(Rot) = %0.6f \n',...
    Error_Identidad,det_Rot);
%------------------------------------------------------------------------------------------
function R = Rot2D(theta)
% Rot2D: matriz de rotación 2D activa (gira el vector) por ángulo theta (rad).
% Por qué se usa: formaliza la rotación como una transformación lineal ortonormal.
R = [cos(theta) -sin(theta); sin(theta) cos(theta)];
end



