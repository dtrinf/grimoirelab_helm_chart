{{/*
Expand the name of the chart.
*/}}
{{- define "grimoirelab.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "grimoirelab.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "grimoirelab.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "grimoirelab.labels" -}}
helm.sh/chart: {{ include "grimoirelab.chart" . }}
{{ include "grimoirelab.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "grimoirelab.selectorLabels" -}}
app.kubernetes.io/name: {{ include "grimoirelab.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
OpenSearch fullname
*/}}
{{- define "grimoirelab.opensearch.fullname" -}}
{{- printf "%s-opensearch" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
OpenSearch Dashboards fullname
*/}}
{{- define "grimoirelab.dashboards.fullname" -}}
{{- printf "%s-dashboards" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
MariaDB fullname
*/}}
{{- define "grimoirelab.mariadb.fullname" -}}
{{- printf "%s-mariadb" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Redis fullname
*/}}
{{- define "grimoirelab.redis.fullname" -}}
{{- printf "%s-redis" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
SortingHat fullname
*/}}
{{- define "grimoirelab.sortinghat.fullname" -}}
{{- printf "%s-sortinghat" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
GrimoireLab (SirMordred) fullname
*/}}
{{- define "grimoirelab.mordred.fullname" -}}
{{- printf "%s-mordred" (include "grimoirelab.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
OpenSearch URL
*/}}
{{- define "grimoirelab.opensearch.url" -}}
{{- printf "http://%s:%v" (include "grimoirelab.opensearch.fullname" .) (.Values.opensearch.service.port | default 9200) }}
{{- end }}

{{/*
MariaDB host
*/}}
{{- define "grimoirelab.mariadb.host" -}}
{{- include "grimoirelab.mariadb.fullname" . }}
{{- end }}

{{/*
Redis host
*/}}
{{- define "grimoirelab.redis.host" -}}
{{- include "grimoirelab.redis.fullname" . }}
{{- end }}

{{/*
Return the MariaDB root password
*/}}
{{- define "grimoirelab.mariadb.rootPassword" -}}
{{- if .Values.mariadb.auth.existingSecret }}
{{- else }}
{{- .Values.mariadb.auth.rootPassword | default "grimoirelab" }}
{{- end }}
{{- end }}

{{/*
Return the MariaDB password
*/}}
{{- define "grimoirelab.mariadb.password" -}}
{{- if .Values.mariadb.auth.existingSecret }}
{{- else }}
{{- .Values.mariadb.auth.password | default "grimoirelab" }}
{{- end }}
{{- end }}

{{/*
Return the MariaDB secret name
*/}}
{{- define "grimoirelab.mariadb.secretName" -}}
{{- if .Values.mariadb.auth.existingSecret }}
{{- .Values.mariadb.auth.existingSecret }}
{{- else }}
{{- printf "%s-mariadb" (include "grimoirelab.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Return the GitHub token secret name
*/}}
{{- define "grimoirelab.github.secretName" -}}
{{- if .Values.github.existingSecret }}
{{- .Values.github.existingSecret }}
{{- else }}
{{- printf "%s-github-tokens" (include "grimoirelab.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Check if GitHub tokens are configured
*/}}
{{- define "grimoirelab.github.hasTokens" -}}
{{- if or .Values.github.tokens .Values.github.existingSecret }}true{{- end }}
{{- end }}

{{/*
Image pull secrets
*/}}
{{- define "grimoirelab.imagePullSecrets" -}}
{{- if .Values.global.imagePullSecrets }}
imagePullSecrets:
{{- range .Values.global.imagePullSecrets }}
  - name: {{ . }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Storage class
*/}}
{{- define "grimoirelab.storageClass" -}}
{{- if .Values.global.storageClass }}
storageClassName: {{ .Values.global.storageClass }}
{{- else if .storageClass }}
storageClassName: {{ .storageClass }}
{{- end }}
{{- end }}

{{/*
Service account name for GrimoireLab
*/}}
{{- define "grimoirelab.serviceAccountName" -}}
{{- if .Values.grimoirelab.serviceAccount.create }}
{{- default (include "grimoirelab.mordred.fullname" .) .Values.grimoirelab.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.grimoirelab.serviceAccount.name }}
{{- end }}
{{- end }}
