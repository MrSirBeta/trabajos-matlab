clc
clear
dimension1 = randi([1,10]);
dimension2 = randi([1,10]);
matriz_aleatoria1 = randi([0 50],dimension1,dimension2);
matriz_aleatoria2 = randi([0 50],dimension1,dimension2);
matriz_sumas = zeros;
for i = (1:dimension1)
    for j = (1:dimension2)
        matriz_sumas(i,j) = matriz_aleatoria1(i,j)+matriz_aleatoria2(i,j);
    end
end
fprintf("Matriz A\n")
disp(matriz_aleatoria1)
fprintf("Matriz B\n")
disp(matriz_aleatoria2)
fprintf("Matriz A+B\n")
disp(matriz_sumas)
