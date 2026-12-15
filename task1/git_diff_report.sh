#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
    printf 'Использование: %s <ссылка на репозиторий> <ветка1> <ветка2>\n' "$0" >&2
    exit 2
fi

repository=$1
branch1=$2
branch2=$3
for branch in "$branch1" "$branch2"; do
    if ! git check-ref-format "refs/heads/$branch"; then
        printf 'Некорректное имя ветки: %q\n' "$branch" >&2
        exit 2
    fi
done

report_branch1=${branch1//%/%25}
report_branch2=${branch2//%/%25}
report_file="diff_report_${report_branch1//\//%2F}_${report_branch2//\//%2F}.txt"
work_dir=$(mktemp -d -- ./.git-diff-report.XXXXXX)
trap 'rm -rf -- "$work_dir"' EXIT

git_dir="$work_dir/repo.git"
git init --bare --quiet "$git_dir"
git --git-dir="$git_dir" fetch --quiet --no-tags --depth=1 -- "$repository" \
    "+refs/heads/$branch1:refs/heads/report-base" \
    "+refs/heads/$branch2:refs/heads/report-target"
git --git-dir="$git_dir" diff --name-status --find-renames --find-copies-harder -z \
    refs/heads/report-base refs/heads/report-target -- > "$work_dir/changes"

declare -A counts=()
declare -A labels=(
    [A]='Добавлено'
    [B]='Разорвано соответствие'
    [C]='Скопировано'
    [D]='Удалено'
    [M]='Изменено'
    [R]='Переименовано'
    [T]='Изменён тип'
    [U]='Не слито'
    [X]='Неизвестный тип изменения'
)
total=0
generated_at=$(date '+%Y-%m-%d %H:%M:%S')
{
    printf '=================================\n'
    printf 'Репозиторий: %q\nВетка 1:\t%q\nВетка 2:\t%q\n' "$repository" "$branch1" "$branch2"
    printf 'Дата генерации: %s\n' "$generated_at"
    printf '=================================\n\nСПИСОК ИЗМЕНЁННЫХ ФАЙЛОВ:\n'

    while IFS= read -r -d '' status && IFS= read -r -d '' path; do
        type=${status:0:1}
        counts[$type]=$(( ${counts[$type]:-0} + 1 ))
        total=$((total + 1))
        if [[ $type == R || $type == C ]]; then
            IFS= read -r -d '' new_path
            printf '%s\t%q -> %q\n' "$status" "$path" "$new_path"
        else
            printf '%s\t%q\n' "$status" "$path"
        fi
    done < "$work_dir/changes"

    if (( total == 0 )); then
        printf 'Изменений нет.\n'
    fi

    printf '\nСТАТИСТИКА:\n'
    for type in A B C D M R T U X; do
        count=${counts[$type]:-0}
        if (( count > 0 )); then
            printf '%s (%s): %d\n' "${labels[$type]}" "$type" "$count"
        fi
    done
    printf 'Всего: %d\n' "$total"
} > "$work_dir/report"

mv -fT -- "$work_dir/report" "$report_file"
printf '%s\n' "$report_file"
