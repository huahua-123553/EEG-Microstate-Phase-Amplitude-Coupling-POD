# -*- coding: utf-8 -*-
"""
Final Optimized LightGBM Classifier for EEG Microstate-PAC Data (compatible version)
Author: ZWH
Date: 2025-10-21
"""

import scipy.io as sio
import numpy as np
import lightgbm as lgb
from sklearn.model_selection import StratifiedKFold
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.preprocessing import StandardScaler
import matplotlib.pyplot as plt
import pandas as pd
import os

# ================== 1. 路径与数据 ==================
hc_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\HC.mat'
pod_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\POD.mat'
save_dir = r'E:\ZWH\微状态处理\LightGBM结果\D组结果'

if not os.path.exists(save_dir):
    os.makedirs(save_dir)

hc_data = sio.loadmat(hc_path)['HC_total']
pod_data = sio.loadmat(pod_path)['HC_total']

print(f"HC shape: {hc_data.shape}, POD shape: {pod_data.shape}")

# ================== 2. 数据组织 ==================
data = np.vstack((hc_data, pod_data))
subjects = data[:, 0]
X = data[:, 1:]
y = np.array([0] * hc_data.shape[0] + [1] * pod_data.shape[0])

print(f"Total samples: {X.shape[0]}, Features per sample: {X.shape[1]}")
print(f"Unique subjects: {len(np.unique(subjects))}")

# 标准化（对每个特征做 z-score）
scaler = StandardScaler()
X = scaler.fit_transform(X)

# ================== 3. 模型参数 ==================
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

# ================== 4. 交叉验证 ==================
skf = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
accuracies = []
y_true_all, y_pred_all = [], []
feature_importances = np.zeros(X.shape[1])

for fold, (train_idx, test_idx) in enumerate(skf.split(X, y), 1):
    X_train, X_test = X[train_idx], X[test_idx]
    y_train, y_test = y[train_idx], y[test_idx]

    model = lgb.LGBMClassifier(**params)
    # 使用 callbacks 实现早停机制（兼容旧版本）
    early_stop = lgb.early_stopping(stopping_rounds=50, verbose=False)
    eval_log = lgb.log_evaluation(period=0)

    model.fit(
        X_train, y_train,
        eval_set=[(X_test, y_test)],
        eval_metric='binary_logloss',
        callbacks=[early_stop, eval_log]
    )

    y_pred = model.predict(X_test)
    acc = accuracy_score(y_test, y_pred)
    accuracies.append(acc)
    y_true_all.extend(y_test)
    y_pred_all.extend(y_pred)

    feature_importances += model.feature_importances_

    print(f"✅ Fold {fold} Accuracy: {acc:.4f}")

# ================== 5. 结果汇总 ==================
mean_acc = np.mean(accuracies)
print("\n==================== Summary ====================")
print(f"✅ Average Accuracy: {mean_acc:.4f}")
print("\nClassification Report:")
report = classification_report(y_true_all, y_pred_all, target_names=['HC', 'POD'])
print(report)

cm = confusion_matrix(y_true_all, y_pred_all)
print("\nConfusion Matrix:")
print(cm)

# ================== 6. 特征重要性 ==================
feature_importances /= skf.n_splits
plt.figure(figsize=(12, 6))
plt.bar(range(X.shape[1]), feature_importances)
plt.xlabel("Feature Index")
plt.ylabel("Importance")
plt.title(f"LightGBM Feature Importance (avg over folds)\nMean Accuracy = {mean_acc:.3f}")
plt.tight_layout()
plt.show()

# ================== 7. 保存结果 ==================
pd.DataFrame({
    'Feature_Index': np.arange(X.shape[1]),
    'Importance': feature_importances
}).to_csv(os.path.join(save_dir, 'feature_importance.csv'), index=False)

pd.DataFrame(cm, index=['HC', 'POD'], columns=['Pred_HC', 'Pred_POD']).to_csv(
    os.path.join(save_dir, 'confusion_matrix.csv')
)

with open(os.path.join(save_dir, 'classification_report.txt'), 'w', encoding='utf-8') as f:
    f.write(f"Average Accuracy: {mean_acc:.4f}\n\n")
    f.write(report)

print(f"\n🎯 所有结果已保存至: {save_dir}")
# ================== 8. SHAP 特征解释分析 ==================
# ================== 8. SHAP 特征解释分析 ==================
import shap

# 使用训练好的最终模型（基于全部数据）
model_final = lgb.LGBMClassifier(**params)
model_final.fit(X, y)

# 计算 SHAP 值
explainer = shap.TreeExplainer(model_final)
shap_values = explainer.shap_values(X)

# 针对 LightGBM 二分类模型的兼容性处理
if isinstance(shap_values, list):
    # 多类别形式（如返回两个矩阵）
    shap_vals = shap_values[1]
else:
    # 二分类单输出形式（直接二维）
    shap_vals = shap_values

# ========== 载入特征名 ==========
# ========== 载入特征名 ==========
feature_name_path = r"E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵_cleaned\D\HC_with_header.xlsx"

if os.path.exists(feature_name_path):
    df_header = pd.read_excel(feature_name_path)
    feature_names = list(df_header.columns[2:])  # 跳过前两列
    # 自动对齐修正
    if len(feature_names) > X.shape[1]:
        feature_names = feature_names[:X.shape[1]]
    elif len(feature_names) < X.shape[1]:
        feature_names += [f"Feature_{i+1}" for i in range(len(feature_names), X.shape[1])]
else:
    feature_names = [f"Feature_{i+1}" for i in range(X.shape[1])]
# 计算平均绝对 SHAP 值（特征重要性）
mean_abs_shap = np.mean(np.abs(shap_vals), axis=0)
sorted_idx = np.argsort(mean_abs_shap)[::-1]

# 取前10个最重要的特征
top_n = 10
top_features = [feature_names[i] for i in sorted_idx[:top_n]]

# 保存特征重要性表
shap_summary = pd.DataFrame({
    'Feature': feature_names,
    'Mean_abs_SHAP': mean_abs_shap
}).sort_values('Mean_abs_SHAP', ascending=False)
shap_summary.to_excel(os.path.join(save_dir, 'SHAP_Feature_Importance.xlsx'), index=False)

print("\n✅ 已计算并保存 SHAP 特征重要性！")

# ========== 画 SHAP 群图 (beeswarm plot) ==========
plt.figure(figsize=(10, 6))
shap.summary_plot(
    shap_vals[:, sorted_idx[:top_n]],
    X[:, sorted_idx[:top_n]],
    feature_names=[feature_names[i] for i in sorted_idx[:top_n]],
    show=False
)
plt.title("Top 10 Features by Mean Absolute SHAP Value")
plt.tight_layout()
plt.savefig(os.path.join(save_dir, 'SHAP_Beeswarm_Top10.png'), dpi=300)
plt.close()

print(f"✅ SHAP 群图已保存至: {save_dir}")
