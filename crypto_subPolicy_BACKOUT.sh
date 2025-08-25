#!/bin/bash

# Variables
cbc_file="/etc/crypto-policies/policies/modules/NO-CBC.pmod"
hmac_file="/etc/crypto-policies/policies/modules/NO-HMAC-SHA1.pmod"
source_conf="/etc/crypto-policies/back-ends/krb5.config"
crypto_policy_dir="/etc/krb5.conf.d"  # Directory containing the crypto policy link
crypto_policy="/etc/krb5.conf.d/crypto-policies" # The actual link
krb5_conf="/etc/krb5.conf"
backup_dir="/var/backups/krb5_backups"

# Function to restore original krb5.conf
restore_krb5_conf() {
    backup_file=$(find "$backup_dir" -wholename "$backup_dir/krb5.conf.*.bak" -printf "%T@ %p\n" | sort -nr | head -n 1 | cut -d ' ' -f 2)

    if [[ -n "$backup_file" ]]; then
        echo "Found backup file: $backup_file"
        echo "cp command: cp -p \"$backup_file\" \"/etc/krb5.conf\""  # Debug: Print the cp command

        if cp -p "$backup_file" "/etc/krb5.conf"; then
            echo "Original krb5.conf restored from $backup_file."
        else
            echo "Error restoring krb5.conf." >&2
            return 1
        fi
    else
        echo "Warning: No backup file for krb5.conf found in $backup_dir. Skipping restoration." >&2
        return 1
    fi
}

# Function to remove custom crypto policy files and link
remove_custom_files() {
    if [ -f "$cbc_file" ]; then
        rm -f "$cbc_file"
        echo "Removed $cbc_file."
    fi

    if [ -f "$hmac_file" ]; then
        rm -f "$hmac_file"
        echo "Removed $hmac_file."
    fi

    if [ -L "$crypto_policy" ]; then # Check that it is a symbolic link
        rm -f "$crypto_policy" # Remove the symbolic link
        echo "Removed symbolic link $crypto_policy."
    fi
}

# Function to reset crypto policy
reset_crypto_policy() {
  update-crypto-policies --set DEFAULT
  echo "Crypto policy reset to default."
}

# Function to reboot the system (optional)
reboot_system() {
  read -p "Do you want to reboot the system after the backout? (y/n): " -n 1 -r
  echo

  if [[ $REPLY =~ ^[Yy]$ ]]; then
    reboot
    echo "System rebooted."
  else
    echo "System not rebooted."
  fi
}

# Restore krb5.conf
restore_krb5_conf

# Remove custom crypto policy files and link
remove_custom_files

# Reset crypto policy
reset_crypto_policy

echo "Crypto Sub Policy backout completed successfully."

# Reboot the system (optional)
reboot_system