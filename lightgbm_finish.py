# -*- coding: utf-8 -*-
"""
Final Optimized LightGBM Classifier for EEG Microstate-PAC Data (compatible version)
Author: ZWH
Date: 2025-10-21
"""

# -*- coding: utf-8 -*-
"""
Created on Mon Feb 23 15:44:24 2026

@author: Administrator
"""

# -*- coding: utf-8 -*-
"""
Leakage-Free LightGBM Classifier
StratifiedGroupKFold + Repeated 5-Fold CV
Author: ZWH (Revised)
"""

import scipy.io as sio
import numpy as np
import lightgbm as lgb
from sklearn.model_selection import StratifiedGroupKFold
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.preprocessing import StandardScaler
import pandas as pd
import os

# ================== 1. 路径 ==================
hc_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵\C\HC.mat'
pod_path = r'E:\ZWH\微状态处理\10组合成大矩阵\10组合成大矩阵\C\POD.mat'
save_dir = r'E:\ZWH\微状态处理\LightGBM结果\C组结果_GroupCV'

if not os.path.exists(save_dir):
    os.makedirs(save_dir)

# ================== 2. 读取数据 ==================
hc_data = sio.loadmat(hc_path)['HC_total']
pod_data = sio.loadmat(pod_path)['HC_total']  # 如果变量名不同请改

print(f"HC shape: {hc_data.shape}, POD shape: {pod_data.shape}")

# 合并
data = np.vstack((hc_data, pod_data))

# 第一列：被试号
groups = data[:, 0]

# 第二列：被试次数（可忽略，只用于确认）
sessions = data[:, 1]

# 从第三列开始是特征
X = data[:, 2:]

# 标签
y = np.array([0] * hc_data.shape[0] + [1] * pod_data.shape[0])

print(f"Total samples: {X.shape[0]}")
print(f"Unique subjects: {len(np.unique(groups))}")
print(f"Features per sample: {X.shape[1]}")

# ================== 3. LightGBM 参数 ==================
params = {
    'objective': 'binary',
    'boosting_type': 'gbdt',
    'num_leaves': 31,
    'max_depth': 6,
    'learning_rate': 0.01,
    'n_estimators': 300,
    'min_data_in_leaf': 30,
    'feature_fraction': 0.8,
    'bagging_fraction': 0.8,
    'bagging_freq': 5,
    'lambda_l1': 0.1,
    'lambda_l2': 0.1,
    'is_unbalance': True,
    'random_state': 42
}

# ================== 4. Repeated Stratified Group 5-Fold ==================
n_splits = 5
n_repeats = 10

all_repeat_accuracies = []
all_y_true = []
all_y_pred = []

for repeat in range(n_repeats):

    sgkf = StratifiedGroupKFold(
        n_splits=n_splits,
        shuffle=True,
        random_state=42 + repeat
    )

    fold_accuracies = []

    print(f"\n========== Repeat {repeat+1} ==========")

    for fold, (train_idx, test_idx) in enumerate(
        sgkf.split(X, y, groups=groups), 1
    ):

        X_train, X_test = X[train_idx], X[test_idx]
        y_train, y_test = y[train_idx], y[test_idx]

        # ✅ 关键：标准化必须在fold内部
        scaler = StandardScaler()
        X_train = scaler.fit_transform(X_train)
        X_test = scaler.transform(X_test)

        model = lgb.LGBMClassifier(**params)
        model.fit(X_train, y_train)

        y_pred = model.predict(X_test)

        acc = accuracy_score(y_test, y_pred)
        fold_accuracies.append(acc)

        all_y_true.extend(y_test)
        all_y_pred.extend(y_pred)

        print(f"Fold {fold} Accuracy: {acc:.4f}")

    repeat_mean = np.mean(fold_accuracies)
    all_repeat_accuracies.append(repeat_mean)

    print(f"Repeat {repeat+1} Mean Accuracy: {repeat_mean:.4f}")

# ================== 5. 最终结果 ==================
final_mean = np.mean(all_repeat_accuracies)
final_std = np.std(all_repeat_accuracies)

print("\n=====================================")
print(f"Final Accuracy = {final_mean:.4f} ± {final_std:.4f}")
print("=====================================\n")

# 分类报告
report = classification_report(all_y_true, all_y_pred, target_names=['HC', 'POD'])
print(report)

# 混淆矩阵
cm = confusion_matrix(all_y_true, all_y_pred)
print("Confusion Matrix:")
print(cm)

# ================== 6. 保存结果 ==================
pd.DataFrame({
    'Repeat_Accuracy': all_repeat_accuracies
}).to_csv(os.path.join(save_dir, 'repeat_accuracies.csv'), index=False)

pd.DataFrame(cm, index=['HC', 'POD'], columns=['Pred_HC', 'Pred_POD']).to_csv(
    os.path.join(save_dir, 'confusion_matrix.csv')
)

with open(os.path.join(save_dir, 'classification_report.txt'), 'w', encoding='utf-8') as f:
    f.write(f"Final Accuracy: {final_mean:.4f} ± {final_std:.4f}\n\n")
    f.write(report)

print(f"\n✅ 所有结果已保存至: {save_dir}")



