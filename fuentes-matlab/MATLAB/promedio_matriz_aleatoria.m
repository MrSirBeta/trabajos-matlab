clc
clear
dimension1 = randi([1,10]);
dimension2 = randi([1,10]);
matriz_aleatoria1 = randi([0 50],dimension1,dimension2);
suma_numeros = 0;
conteo = 0;
for i = (1:dimension1)
    for j = (1:dimension2)
        suma_numeros = suma_numeros+matriz_aleatoria1(i,j);
        conteo=conteo+1;
    end
end
promedio=suma_numeros/conteo;
fprintf("Matriz A\n")
disp(matriz_aleatoria1)
fprintf("El promedio es: ")
disp(promedio)
promedio2= mean(matriz_aleatoria1,"all"); 
disp(promedio2)
