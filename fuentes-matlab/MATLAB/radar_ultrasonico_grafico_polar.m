clc
clear
%Graficacion polar
%conjunto de datos de distancia y angulo
Distancia=[10 20 25 15 9 26 40 56 70 82 14 5]; % distancia medida en cm
Angle=linspace(0,180,length(Distance)); %angulo de grados
%
%conversion de grados a radianes
Angles_In_Radians=deg2rad(Angle);
%creacion del grafico polar
polarplot(Angles_In_Radians,Distance,'r-o');
title('Distancia medida por el sensor de Ultrasonido HC-SR04')
grind on
