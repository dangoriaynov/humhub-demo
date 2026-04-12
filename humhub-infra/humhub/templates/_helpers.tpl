{{/*
Expand the name of the chart.
*/}}
{{- define "humhub.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "humhub.fullname" -}}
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
{{- define "humhub.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "humhub.labels" -}}
helm.sh/chart: {{ include "humhub.chart" . }}
{{ include "humhub.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "humhub.selectorLabels" -}}
app.kubernetes.io/name: {{ include "humhub.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "humhub.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "humhub.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Return the proper HumHub image name
*/}}
{{- define "humhub.image" -}}
{{- $registryName := .Values.image.registry -}}
{{- $repositoryName := .Values.image.repository -}}
{{- $tag := .Values.image.tag | toString -}}
{{- if .Values.global }}
  {{- if .Values.global.imageRegistry }}
    {{- $registryName = .Values.global.imageRegistry -}}
  {{- end }}
{{- end }}
{{- if $registryName }}
{{- printf "%s/%s:%s" $registryName $repositoryName $tag -}}
{{- else }}
{{- printf "%s:%s" $repositoryName $tag -}}
{{- end }}
{{- end }}

{{/*
Return the MySQL hostname
*/}}
{{- define "humhub.databaseHost" -}}
{{- if .Values.mariadb.enabled }}
{{- printf "%s-mariadb" (include "humhub.fullname" .) -}}
{{- else }}
{{- .Values.externalDatabase.host -}}
{{- end }}
{{- end }}

{{/*
Return the database port
*/}}
{{- define "humhub.databasePort" -}}
{{- if .Values.mariadb.enabled }}
{{- printf "3306" -}}
{{- else }}
{{- .Values.externalDatabase.port | toString -}}
{{- end }}
{{- end }}

{{/*
Return the database name
*/}}
{{- define "humhub.databaseName" -}}
{{- if .Values.mariadb.enabled }}
{{- .Values.mariadb.auth.database -}}
{{- else }}
{{- .Values.externalDatabase.database -}}
{{- end }}
{{- end }}

{{/*
Return the database user
*/}}
{{- define "humhub.databaseUser" -}}
{{- if .Values.mariadb.enabled }}
{{- .Values.mariadb.auth.username -}}
{{- else }}
{{- .Values.externalDatabase.user -}}
{{- end }}
{{- end }}

{{/*
Return the database secret name
*/}}
{{- define "humhub.databaseSecretName" -}}
{{- if .Values.mariadb.enabled }}
{{- printf "%s-mariadb" (include "humhub.fullname" .) -}}
{{- else if .Values.externalDatabase.existingSecret }}
{{- .Values.externalDatabase.existingSecret -}}
{{- else }}
{{- printf "%s-externaldb" (include "humhub.fullname" .) -}}
{{- end }}
{{- end }}

{{/*
Return the HumHub secret name
*/}}
{{- define "humhub.secretName" -}}
{{- printf "%s" (include "humhub.fullname" .) -}}
{{- end }}
