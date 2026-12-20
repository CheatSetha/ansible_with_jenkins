{{- $levels := list "CRITICAL" "HIGH" "MEDIUM" "LOW" "UNKNOWN" -}}
{{- $count := dict "CRITICAL" 0 "HIGH" 0 "MEDIUM" 0 "LOW" 0 "UNKNOWN" 0 -}}
{{- range . -}}{{- range .Vulnerabilities -}}
  {{- $s := toString .Severity -}}
  {{- $_ := set $count $s (add (get $count $s) 1) -}}
{{- end -}}{{- end -}}
========== DEPENDENCY CHECK ==========
{{- range $levels }}
{{ printf "%-10s %v" . (get $count .) }}
{{- end }}

CRITICAL packages (installed -> fixed in):
{{- range . }}{{ range .Vulnerabilities }}{{ if eq (toString .Severity) "CRITICAL" }}
  {{ .PkgName }} {{ .InstalledVersion }} -> {{ .FixedVersion | default "no fix yet" }}  ({{ .VulnerabilityID }})
{{- end }}{{ end }}{{ end }}
======================================
