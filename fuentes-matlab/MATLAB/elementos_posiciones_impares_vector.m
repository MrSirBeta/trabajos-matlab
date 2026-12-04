clear;
clc;
Array=[-1 7 2 0 -5 -3];
T=size(Array);
Temp_Array=zeros;
for i=1:2:T(2) % el ciclo for es para repetir un numero determinado de veces a intervalos
    % que yo escoja una operacion. % el 1: es que inicia de la posicion uno
    % o inicial. el 2: es en pasos de cuanto voy a leer el vector, i es una
    % variable
    Temp_Array(i)=Array(i);
end
disp(Temp_Array)
