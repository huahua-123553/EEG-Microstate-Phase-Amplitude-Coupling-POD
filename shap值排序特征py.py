# -*- coding: utf-8 -*-
"""
Created on Fri Oct 31 13:44:02 2025

@author: Administrator
"""

# -*- coding: utf-8 -*-
"""
LightGBM + SHAP Ranking Incremental Feature Evaluation
Author: ZWH
Date: 2025-10-31
"""

import scipy.io as sio
import numpy as np
import lightgbm as lgb
from sklearn.model_selection import StratifiedKFold
from sklearn.metrics import accuracy_score
from sklearn.preprocessing import StandardScaler
import matplotlib.pyplot as plt
import pandas as pd
import os
import shap

# ================== 1. 路径与数据 ==================
hc_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\HC.mat'
pod_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\POD.mat'
save_dir = r'E:\ZWH\微状态处理\LightGBM结果\D组结果'

if not os.path.exists(save_dir):
    os.makedirs(save_dir)

hc_data = sio.loadmat(hc_path)['HC_total']
pod_data = sio.loadmat(pod_path)['HC_total']

data = np.vstack((hc_data, pod_data))
X = data[:, 1:]
y = np.array([0] * hc_data.shape[0] + [1] * pod_data.shape[0])

# 标准化
scaler = StandardScaler()
X = scaler.fit_transform(X)

# ================== 2. LightGBM 参数 ==================
params = {
    'objective': 'binary',
    'boosting_type': 'gbdt',
    'num_leaves': 31,
    'max_depth': 6,
    'learning_rate': 0.01,
    'n_estimators': 1000,
    'min_data_in_leaf': 30,
    'feature_fraction': 0.8,
    'bagging_fraction': 0.8,
    'bagging_freq': 5,
    'lambda_l1': 0.1,
    'lambda_l2': 0.1,
    'is_unbalance': True,
    'random_state': 42
}

# ================== 3. 计算 SHAP 特征排序 ==================
model_final = lgb.LGBMClassifier(**params)
model_final.fit(X, y)
explainer = shap.TreeExplainer(model_final)
shap_values = explainer.shap_values(X)

if isinstance(shap_values, list):
    shap_vals = shap_values[1]
else:
    shap_vals = shap_values

# 载入特征名
feature_name_path = r"E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\HC_with_header.xlsx"
if os.path.exists(feature_name_path):
    df_header = pd.read_excel(feature_name_path)
    feature_names = list(df_header.columns[2:])
    if len(feature_names) > X.shape[1]:
        feature_names = feature_names[:X.shape[1]]
    elif len(feature_names) < X.shape[1]:
        feature_names += [f"Feature_{i+1}" for i in range(len(feature_names), X.shape[1])]
else:
    feature_names = [f"Feature_{i+1}" for i in range(X.shape[1])]

# 计算平均绝对 SHAP 值并排序
mean_abs_shap = np.mean(np.abs(shap_vals), axis=0)
sorted_idx = np.argsort(mean_abs_shap)[::-1]

shap_summary = pd.DataFrame({
    'Feature': [feature_names[i] for i in sorted_idx],
    'Mean_abs_SHAP': mean_abs_shap[sorted_idx]
})
shap_summary.to_excel(os.path.join(save_dir, 'SHAP_Feature_Importance.xlsx'), index=False)

print("✅ SHAP 排序已完成！")

# ================== 4. 逐步增加特征计算准确率 ==================
# ================== 4. 逐步增加特征计算准确率（含标准差） ==================
skf = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
max_k = 40

mean_accuracies = []
std_accuracies = []

for k in range(1, max_k + 1):
    selected_features = sorted_idx[:k]
    X_k = X[:, selected_features]
    accs = []

    for train_idx, test_idx in skf.split(X_k, y):
        X_train, X_test = X_k[train_idx], X_k[test_idx]
        y_train, y_test = y[train_idx], y[test_idx]
        model = lgb.LGBMClassifier(**params)
        model.fit(X_train, y_train)
        y_pred = model.predict(X_test)
        accs.append(accuracy_score(y_test, y_pred))

    mean_acc = np.mean(accs)
    std_acc = np.std(accs)

    mean_accuracies.append(mean_acc)
    std_accuracies.append(std_acc)

    print(f"Top {k} Features → Mean acc = {mean_acc:.4f}, Std = {std_acc:.4f}")

# ================== 5. 保存数值结果 ==================
df_result = pd.DataFrame({
    'Top_K_Features': range(1, max_k + 1),
    'Mean_Accuracy': mean_accuracies,
    'Std_Accuracy': std_accuracies
})

save_path_excel = os.path.join(save_dir, 'Accuracy_vs_FeatureCount_withSTD.xlsx')
df_result.to_excel(save_path_excel, index=False)

print(f"📊 已保存包含均值和标准差的结果至：{save_path_excel}")

