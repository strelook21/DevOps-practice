#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 || -z $2 || $2 == *$'\n'* ]]; then
    printf 'Использование: %s <лог-файл> <непустое ключевое слово для поиска>\n' "$0" >&2
    exit 2
fi

log_file=$1
keyword=$2
if [[ ! -f $log_file || ! -r $log_file ]]; then
    printf 'Лог-файл недоступен для чтения: %q\n' "$log_file" >&2
    exit 1
fi

output_dir=$(dirname -- "$log_file")
count_file="$log_file.count.txt"
matches_file="$log_file.matches.txt"
work_dir=$(mktemp -d -- "$output_dir/.log-search.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT

if grep -aFn -- "$keyword" < "$log_file" > "$work_dir/matches"; then
    match_count=$(wc -l < "$work_dir/matches")
else
    grep_status=$?
    if (( grep_status != 1 )); then
        exit "$grep_status"
    fi
    match_count=0
fi
printf '%d\n' "$match_count" > "$work_dir/count"

# Keep concurrent invocations from publishing files from different searches together.
exec 9< "$output_dir"
flock -x 9
if [[ -d $count_file || -d $matches_file ]]; then
    printf 'Путь одного из выходных файлов занят каталогом.\n' >&2
    exit 1
fi
mv -fT -- "$work_dir/matches" "$matches_file"
mv -fT -- "$work_dir/count" "$count_file"

printf 'Найдено строк: %d\n' "$match_count"
printf 'Файл с количеством: %s\nФайл с совпадениями: %s\n' "$count_file" "$matches_file"
cat -- "$matches_file"
