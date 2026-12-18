# Carrega a configuração e todos os módulos. Espera que `repo` já exista.
source(file.path(repo, "config", "config.R"), encoding = "UTF-8")
for (.f in sort(list.files(file.path(repo, "R"), pattern = "^[0-9]{2}_.*\\.R$", full.names = TRUE)))
  source(.f, encoding = "UTF-8")
