function angleWrapped = wrapToPiLocal(angleValue)
%WRAPTOPILOCAL 将角度值回卷到 [-pi, pi) 区间。
%   该函数主要用于雷达方位角处理，保证角度创新不会因为 2*pi 周期跳变
%   而产生错误的大残差。

angleWrapped = mod(angleValue + pi, 2 * pi) - pi;
end
