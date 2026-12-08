if [[ "$(tty 2>/dev/null)" == "/dev/tty1" ]] && grep -q "kuilinga_install" /proc/cmdline; then
    clear
    sudo kuilinga-install
    echo
    echo "L'installateur a terminé ou a été annulé."
    echo "Appuyez sur [Entrée] pour ouvrir un terminal de dépannage, ou tapez 'reboot' pour redémarrer."
    read -r
fi
