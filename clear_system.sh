#!/bin/bash

# Цветной вывод для лучшей читаемости
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Функция для получения занятого места на диске в байтах
get_used_space() {
    df --output=used / | tail -n 1
}

# Функция для получения размера домашней директории в байтах
get_home_size() {
    du -s ~/ 2>/dev/null | cut -f1
}

# Функция для конвертации KB в MB
kb_to_mb() {
    echo "scale=2; $1 / 1024" | bc
}

# Сохраняем начальные размеры
INITIAL_DISK_USED=$(get_used_space)
INITIAL_HOME_SIZE=$(get_home_size)

echo -e "${BLUE}=== Начинаем очистку системы ===${NC}"

# Функция для вывода статуса
print_status() {
    echo -e "${GREEN}>>> $1${NC}"
}

# Функция для вывода предупреждений
print_warning() {
    echo -e "${YELLOW}>>> $1${NC}"
}

# Очистка кэша pacman
print_status "Очистка кэша pacman..."
sudo pacman -Scc --noconfirm
sudo rm -rf /var/cache/pacman/pkg/*

# Удаление неиспользуемых пакетов (сирот)
print_status "Удаление пакетов-сирот..."
orphans=$(pacman -Qtdq)
if [ -n "$orphans" ]; then
    sudo pacman -Rns $orphans --noconfirm
else
    echo "Пакетов-сирот не найдено"
fi

# Очистка кэша журналов systemd
print_status "Очистка журналов systemd..."
sudo journalctl --vacuum-size=50M

# Очистка кэша Firefox
print_status "Очистка кэша Firefox..."
if [ -d ~/.cache/mozilla/firefox ]; then
    rm -rf ~/.cache/mozilla/firefox/*default-release/cache2
    rm -rf ~/.cache/mozilla/firefox/*default-release/safebrowsing
fi


# Очистка кэша шейдеров
print_status "Очистка кэша шейдеров..."
rm -rf ~/.cache/mesa_shader_cache/*
rm -rf ~/.cache/mesa_shader_cache_db/*
rm -rf ~/.cache/radv_builtin_shaders/*

# Очистка кэша Neovim
print_status "Очистка кэша Neovim..."
rm -rf ~/.cache/nvim/*
rm -rf ~/.local/share/nvim/swap/*
rm -rf ~/.local/share/nvim/undo/*

# Очистка кэша шрифтов
print_status "Очистка кэша шрифтов..."
rm -rf ~/.cache/fontconfig/*
fc-cache -f

# Очистка кэша Rofi
print_status "Очистка кэша Rofi..."
rm -f ~/.cache/rofi-*.druncache
rm -f ~/.cache/rofi-*.txt

# Очистка временных файлов - теперь с безопасными исключениями
print_status "Очистка временных файлов..."
sudo find /tmp -maxdepth 1 -not -path "/tmp" -not -name "systemd-private*" -exec rm -rf {} \;
sudo find /tmp/systemd-private*/tmp -type f -exec rm -f {} \;

# Очистка кэша пользователя
print_status "Очистка кэша пользователя..."
# rm -rf ~/.cache/chromium
# rm -rf ~/.cache/google-chrome
rm -rf ~/.cache/thumbnails/*

# Очистка старых логов
print_status "Очистка старых логов..."
sudo find /var/log -type f -name "*.old" -delete
sudo find /var/log -type f -name "*.gz" -delete

# Очистка старых снапшотов btrfs если есть
if command -v btrfs > /dev/null; then
    print_status "Проверка и очистка снапшотов btrfs..."
    sudo btrfs subvolume list / &>/dev/null && sudo btrfs subvolume delete /.snapshots/*
fi

# Очистка кэша zsh
print_status "Очистка кэша zsh..."
rm -f ~/.zcompdump*
rm -f ~/.zsh_history.new

# Удаление старых ядер (больше не оставляет никаких кроме используемого)
print_status "Удаление старых ядер (paccache -rk2)..."
sudo paccache -rk0

echo -e "${BLUE}=== Очистка системы завершена ===${NC}"

# Получаем конечные размеры
FINAL_DISK_USED=$(get_used_space)
FINAL_HOME_SIZE=$(get_home_size)

# Вычисляем разницу в MB
DISK_SAVED_MB=$(kb_to_mb $((INITIAL_DISK_USED - FINAL_DISK_USED)))
HOME_SAVED_MB=$(kb_to_mb $((INITIAL_HOME_SIZE - FINAL_HOME_SIZE)))

echo -e "\n${GREEN}Статистика очистки:${NC}"
echo -e "Освобождено на системном разделе: ${GREEN}${DISK_SAVED_MB} MB${NC}"
echo -e "Освобождено в домашней директории: ${GREEN}${HOME_SAVED_MB} MB${NC}"

# Показать информацию о свободном месте
print_status "Информация о дисковом пространстве:"
df -h /

# Показать размер домашней директории
print_status "Размер домашней директории:"
du -sh ~/ 2>/dev/null 
