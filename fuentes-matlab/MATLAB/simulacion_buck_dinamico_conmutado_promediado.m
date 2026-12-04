clear all
clc
Vg=12;
V=6;
L=100e-6;
C=50e-6;
R=6;

D=V/Vg;
IL=V/R;

Fsw=50e3;
Tsw=1/Fsw;

dt=1e-7;
Tmax=20e-3;
t=0:dt:Tmax;
imax=length(t);

% Modelo conmutado:
iL_sw=zeros(size(t));
vC_sw=iL_sw;
d_sw=iL_sw;
u_sw=iL_sw;
D0=0.5;
t_pwm=0;

for(i=1:1:imax)

    %Duty Cycle
    d_sw(i)=D0;
    if(t(i)>=12e-3)
        d_sw(i)=D0+1/100;
    end

    %PWM
    if(t_pwm>=Tsw)
        t_pwm=0;
    end
    if(t_pwm<=d_sw(i)*Tsw)
        u_sw(i)=1;
    else
        u_sw(i)=0;
    end
    t_pwm=t_pwm+dt;

    %Ecuaciones DIF
    if(i==1)
        u_sw(i)=1;
        diL_dt_sw=(Vg*u_sw(i)-0)/L;
        dvC_dt_sw=(0-0/R)/C;
        iL_sw(i)=0;
        vC_sw(i)=0;
    else
        diL_dt_sw=(Vg*u_sw(i)-vC_sw(i-1))/L;
        dVc_dt_sw=(iL_sw(i-1)-vC_sw(i-1)/R)/C;
        iL_sw(i)=diL_dt_sw*dt+iL_sw(i-1);
        vC_sw(i)=dVc_dt_sw*dt+vC_sw(i-1);

        %Accion Diodo
        if(iL_sw(i)<0)
            iL_sw(i)=0;
        end
    end
end
% 
figure(1)
subplot(2,1,1)
plot(t,vC_sw,'r','LineWidth',1)
xlim([10e-3,20e-3])
% 
subplot(2,1,2)
plot(t,iL_sw,'r','LineWidth',1)
xlim([10e-3,20e-3])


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
% 
 D0=0.5;
% 
 for(i=1:1:imax)
% 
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
% 
  if(iL(i)<0)
%      iL(i)=0;
  end;
 end;
 end;
% 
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
