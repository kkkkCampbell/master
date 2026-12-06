#!/bin/sh
# sh <(wget -qO- https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/opera-proxy-installer.sh)
service zeroblock stop

# Определение пакетного менеджера
if [ -x /usr/bin/apk ]; then
    PKG_MGR="apk"
else
    PKG_MGR="opkg"
fi

clear

echo "--> Скачиваем установочные пакеты"
if [ "$PKG_MGR" = "apk" ]; then
    wget -q -O /tmp/opera-proxy.apk "https://github.com/kkkkCampbell/master/raw/refs/heads/opera-proxy/apk/opera-proxy-1.32.0-r1_aarch64_cortex-a53.apk"
    wget -q -O /tmp/luci-app-opera-proxy.apk "https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/apk/luci-app-opera-proxy-1.32.0-r1_all.apk"
    wget -q -O /tmp/luci-i18n-opera-proxy-ru.apk "https://github.com/kkkkCampbell/master/raw/refs/heads/opera-proxy/apk/luci-i18n-opera-proxy-ru-1.32.0-r1_all.apk"
else
    wget -q -O /tmp/luci-app-opera-proxy.ipk "https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/ipk/luci-app-opera-proxy_1.32.0-r1_all.ipk"
    wget -q -O /tmp/opera-proxy.ipk "https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/ipk/opera-proxy_1.32.0-r1_aarch64_cortex-a53.ipk"
    wget -q -O /tmp/luci-i18n-opera-proxy-ru.ipk "https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/ipk/luci-i18n-opera-proxy-ru_1.32.0-r1_all.ipk"
fi


echo "--> Удаляем opera-proxy"
echo

# Удаление пакетов
if [ "$PKG_MGR" = "apk" ]; then
    apk del opera-proxy luci-app-opera-proxy luci-i18n-opera-proxy-ru 2>/dev/null
else
    opkg remove --force-depends opera-proxy luci-app-opera-proxy luci-i18n-opera-proxy-ru 2>/dev/null
fi

# Удаление оставшихся файлов
rm -f /etc/init.d/opera-proxy /etc/config/opera-proxy

echo
echo "--> Устанавливаем opera-proxy"
echo

# Установка пакетов
if [ "$PKG_MGR" = "apk" ]; then
    apk add --allow-untrusted /tmp/opera-proxy.apk /tmp/luci-app-opera-proxy.apk /tmp/luci-i18n-opera-proxy-ru.apk
else
    opkg install /tmp/luci-app-opera-proxy.ipk /tmp/opera-proxy.ipk /tmp/luci-i18n-opera-proxy-ru.ipk
fi

echo
echo "--> Меняем конфигурацию opera-proxy"

# Замена конфигурации
wget -q -O /etc/config/opera-proxy "https://raw.githubusercontent.com/kkkkCampbell/master/refs/heads/opera-proxy/opera-proxy"
sleep 1
LANIP=$(ip -4 -o addr show br-lan | awk '{print $4}' | cut -d/ -f1)
sed -i "s|127\.0\.0\.1:6789|$LANIP:6789|" /etc/config/opera-proxy

echo "--> Включаем смешанный прокси в секции awg10"
# Включение прокси на awg10
uci set zeroblock.awg10.enable_mixed_proxy='1'
uci set zeroblock.awg10.mixed_port='6789'
uci commit zeroblock
sync
sleep 1

echo "--> Запускаем службы"
# Перезапуск службы
/etc/init.d/opera-proxy stop
sleep 5
/etc/init.d/opera-proxy start
sleep 25 && /etc/init.d/opera-proxy reload &

service zeroblock start

echo
echo "Работы на объекте завершены.
В течение одной-двух минут opera-proxy должна заработать. 
При условии, что WARP (awg10) у вас рабочий."
echo
