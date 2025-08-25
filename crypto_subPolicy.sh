#!/bin/bash

# Variables
cbc_file="/etc/crypto-policies/policies/modules/NO-CBC.pmod"
hmac_file="/etc/crypto-policies/policies/modules/NO-HMAC-SHA1.pmod"
source_conf="/etc/crypto-policies/back-ends/krb5.config"
crypto_policy_dir="/etc/krb5.conf.d"  # Directory containing the crypto policy link
crypto_policy="/etc/krb5.conf.d/crypto-policies" # The actual link
krb5_conf="/etc/krb5.conf"
backup_dir="/var/backups/krb5_backups"

# Function to backup files
create_backups() {
    # Check if the backup directory exists, and create it if it doesn't
    if [ ! -d "$backup_dir" ]; then
        mkdir -p "$backup_dir"
        if [[ $? -ne 0 ]]; then
            echo "Error: Could not create backup directory '$backup_dir'." >&2
            return 1  # Return an error code instead of exiting the whole script
        fi
    fi

    # Create backup of krb5_conf in the correct directory
    timestamp=$(date +"%Y%m%d%H%M%S")
    backup_file="$backup_dir/krb5.conf.$timestamp.bak"
    if ! cp -p "$krb5_conf" "$backup_file"; then # Check for cp errors
        echo "Error creating backup." >&2
        return 1 # Return an error code
    fi

    echo "Backup created: $backup_file" # Success message
}

# Function to remove permitted_enctypes and allow_weak_crypto
remove_weak_crypto_settings() {
    sed -i '/^.*permitted_enctypes.*$/d' "$krb5_conf"
    sed -i '/^.*allow_weak_crypto.*$/d' "$krb5_conf"
    echo "Removed weak crypto settings from $krb5_conf"
}

# Function to create the crypto policy symbolic link
create_crypto_link() {
    ln -sf "$source_conf" "$crypto_policy"
    echo "Created symbolic link $crypto_policy -> $source_conf"
}

# Function to create the Sub Crypto Policy files
create_pmod_files() {
    touch "$cbc_file"
    cat << EOF >> "$cbc_file"
cipher@tls = -*-CBC
cipher = -*-CBC
cipher@ssh = -*-CBC
EOF
    echo "Created $cbc_file"

    touch "$hmac_file"
    cat << EOF >> "$hmac_file"
mac@ssh = -HMAC-SHA1
EOF
    echo "Created $hmac_file"
}

# Function to set the system-wide crypto sub-policy
set_crypto_sub_policy() {
    update-crypto-policies --set DEFAULT:NO-CBC:NO-SHA1:NO-HMAC-SHA1
    echo "Set system-wide crypto sub-policy."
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

# Create backups of configuration files
create_backups

# Remove weak crypto settings from krb5.conf
remove_weak_crypto_settings

# Create symbolic link for crypto policy
create_crypto_link

# Create Sub Crypto Policy files
create_pmod_files

# Set system-wide crypto sub-policy
set_crypto_sub_policy

echo "Crypto Sub Policy completed successfully."

# Reboot the system (optional)
reboot_system