clear
clc
Matrix=[5 17 -3 8 0 -1 12 15 20 -6 6 4 -7 16];
T=length(Matrix); Data_Neg=zeros; D=0;C=0;Data_Pos=zeros;
for i=1:T
    if(Matrix(i)>0)
            if((mod(Matrix(i),3)==0)||(mod(Matrix(i),5==0)))
    C=C+1;
    Data_Pos(C)=Matrix(i)*2;
            end
    end
    if(Matrix(i)<0 && Matrix(i)>-5)
    D=D+1;
    Data_Neg(D)=Matrix(i)^3;
    end
end
disp(Data_Neg)
disp(Data_Pos)
