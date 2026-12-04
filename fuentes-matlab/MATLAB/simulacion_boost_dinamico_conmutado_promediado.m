clear all
clc
Vg=12;
L=100e-6;
C=100e-6;

Fsw=50e3;
Tsw=1/Fsw;

R=12;
Vc=24;

Dp=Vg/Vc;
D=1-Dp

IL=Vc/(R*Dp)
return

Tmax=30e-3;
Tmin=12e-3;
dt=1e-7;

t=0:dt:Tmax;
Tam=length(t);

% Modelo conmutado:
iL_sw=zeros(size(t));
vC_sw=zeros(size(t));
d_sw=zeros(size(t));
u=0;
T_pwm=0;

IL0=IL*1;
Vc0=Vc*1;

for(i=1:1:Tam)

    %Duty Cycle
    d_sw(i)=D;
    if(t(i)>=15e-3)
        d_sw(i)=D+1/100;
    end

    %PWM
    if(T_pwm<d_sw(i)*Tsw)
        u=1;
    else 
        u=0;
    end
    T_pwm=T_pwm+dt;
    if(T_pwm>=Tsw)
        T_pwm=0;
    end
   
    %Ecuaciones DIF
    if(i==1)
        diL_dt_sw=(Vg-Vc0*(1-u))/L;
        dvC_dt_sw=(IL0*(1-u)-Vc/R)/C;
        iL_sw(i)=IL0+diL_dt_sw*dt;
        vC_sw(i)=Vc0+dvC_dt_sw*dt;
    else
        diL_dt_sw=(Vg-vC_sw(i-1)*(1-u))/L;
        dvC_dt_sw=(iL_sw(i-1)*(1-u)-vC_sw(i-1)/R)/C;
        iL_sw(i)=iL_sw(i-1)+diL_dt_sw*dt;
        vC_sw(i)=vC_sw(i-1)+dvC_dt_sw*dt;
    end
        %Accion Diodo
        if(iL_sw(i)<0)
            iL_sw(i)=0;
        end
end
% 
figure(1)
subplot(2,1,1)
plot(t,vC_sw,'b','LineWidth',2);
xlabel('Time[s]');
ylabel('v_C[V]');
xlim([Tmin,Tmax]);
% 
subplot(2,1,2)
plot(t,iL_sw,'b','LineWidth',2);
xlabel('Time[s]');
ylabel('i_L[A]');
xlim([Tmin,Tmax]);

return
% % con lo siguiente se compara con psim
% 
% load("data_buck.mat");
% % 
% figure(1)
% subplot(2,1,1)
% hold on
% plot(Time_buck,Vo_buck,'g','LineWidth',1)
% hold off
% xlim([10e-3,20e-3])
% % 
% subplot(2,1,2)
% hold on
% plot(Time_buck,IL_buck,'g','LineWidth',1)
% hold off
% xlim([10e-3,20e-3])
% % 
% return

% %Modelo promediado:
% 
iL=zeros(size(t));
vC=iL;
d=iL;
% % 
D0=0.5;
% % 
for(i=1:1:imax)
% % 
d(i)=D0;
      if (t(i)>=12e-3)
         d(i)=D0+1/100;
      end
  % Ecuaciones diferenciales
  if(i==1)
      diL_dt=(Vg*d-0)/L;
      dVc_dt=(0-0/R)/C;
      iL(i)=0;
     vC(i)=0;
 
  else
     diL_dt=(Vg*d(i)-vC(i-1))/L;
      dVc_dt=(iL(i-1)-vC(i-1)/R)/C;
      iL(i)=diL_dt*dt+iL(i-1);
    vC(i)=dVc_dt*dt+vC(i-1);
 
%  % Accion del diodo:
% % 
  if(iL(i)<0)
     iL(i)=0;
 end;
 end;
  end;
% % 
 figure(1)
  subplot(2,1,1)
  hold on
  plot(t,vC,'g','LineWidth',1)
  hold off
  xlim([10e-3,20e-3])
 
  subplot(2,1,2)
 hold on
  plot(t,iL,'g','LineWidth',1)
  hold off
  xlim([10e-3,20e-3])
