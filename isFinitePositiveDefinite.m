function flag = isFinitePositiveDefinite(matrixValue)
%ISFINITEPOSITIVEDEFINITE 判断矩阵是否有限且对称正定。
%   该检查主要用于滤波过程中验证：
%   1. 预测协方差是否仍为有效协方差矩阵；
%   2. 创新协方差是否可逆且适合继续进行增益计算。

flag = all(isfinite(matrixValue), "all");
if ~flag
    return;
end

% 数值舍入误差可能破坏严格对称性，因此先对称化再做 Cholesky 检验。
matrixValue = (matrixValue + matrixValue') / 2;
[~, cholFlag] = chol(matrixValue);
flag = cholFlag == 0;
end
