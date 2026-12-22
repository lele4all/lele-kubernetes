{{/*
Base name of every object: <release>-catalog, or the release name alone if it already contains "catalog".
*/}}
{{- define "catalog.fullname" -}}
{{- if contains "catalog" .Release.Name }}
{{- .Release.Name | trunc 52 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-catalog" .Release.Name | trunc 52 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "catalog.dbName" -}}
{{- printf "%s-db" (include "catalog.fullname" .) }}
{{- end }}

{{/*
The Secret with the database credentials: the one the user gave, or the one the chart creates.
*/}}
{{- define "catalog.dbSecret" -}}
{{- default (include "catalog.dbName" .) .Values.database.existingSecret }}
{{- end }}

{{- define "catalog.commonLabels" -}}
app.kubernetes.io/part-of: lele-shop
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end }}

{{- define "catalog.selectorLabels" -}}
app.kubernetes.io/name: catalog
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "catalog.labels" -}}
{{ include "catalog.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/component: api
{{ include "catalog.commonLabels" . }}
{{- end }}

{{- define "catalog.dbSelectorLabels" -}}
app.kubernetes.io/name: catalog-db
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "catalog.dbLabels" -}}
{{ include "catalog.dbSelectorLabels" . }}
app.kubernetes.io/component: database
{{ include "catalog.commonLabels" . }}
{{- end }}

{{/*
Pod and container security settings shared by every container of the chart.
*/}}
{{- define "catalog.containerSecurityContext" -}}
allowPrivilegeEscalation: false
readOnlyRootFilesystem: true
capabilities:
  drop: ["ALL"]
{{- end }}
