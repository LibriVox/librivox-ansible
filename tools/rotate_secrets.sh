#!/bin/bash
set -eu

# Generate new random secrets for librivox-ansible vaults and print the
# ansible-vault command to edit them manually.
#
# Note: DB passwords and backups_gpg_passphrase use [A-Za-z0-9] only because
# roles/backup/templates/backup passes them unquoted to /bin/sh.

rand_alnum() {
    local len="$1"
    LC_ALL=C tr -dc 'A-Za-z0-9' < /dev/urandom | head -c "$len"
}

rand_wp_salt() {
    LC_ALL=C tr -dc 'A-Za-z0-9!@#%^&*()_=+[]{}:;,.?/-' < /dev/urandom | head -c 64
}

jo_plain="$(rand_alnum 16)"
mc_plain="$(rand_alnum 16)"
jo_hash="$(openssl passwd -6 "$jo_plain")"
mc_hash="$(openssl passwd -6 "$mc_plain")"

cat <<EOF
# === Copy-paste into your vault YAML ===

catalog_db_password: $(rand_alnum 32)
blog_db_password: $(rand_alnum 32)
forum_db_password: $(rand_alnum 32)
wiki_db_password: $(rand_alnum 32)
codeigniter_encryption_key: $(rand_alnum 32)
wiki_secret_key: $(openssl rand -hex 32)
wiki_upgrade_key: $(openssl rand -hex 8)
backups_gpg_passphrase: $(rand_alnum 32)

# Plaintext for jo (send out-of-band; do not deploy plaintext): ${jo_plain}
jo_password: '${jo_hash}'
# Plaintext for mc (send out-of-band; do not deploy plaintext): ${mc_plain}
mc_password: '${mc_hash}'

blog_wp_salt: |
  define('AUTH_KEY',         '$(rand_wp_salt)');
  define('SECURE_AUTH_KEY',  '$(rand_wp_salt)');
  define('LOGGED_IN_KEY',    '$(rand_wp_salt)');
  define('NONCE_KEY',        '$(rand_wp_salt)');
  define('AUTH_SALT',        '$(rand_wp_salt)');
  define('SECURE_AUTH_SALT', '$(rand_wp_salt)');
  define('LOGGED_IN_SALT',   '$(rand_wp_salt)');
  define('NONCE_SALT',       '$(rand_wp_salt)');

# === External credentials (rotate at provider first, then update in vault) ===
# - iarchive_uploader_access_key / iarchive_uploader_secret_key (https://archive.org/account/s3.php)
# - codeigniter_smtp_password / mediawiki_smtp_password / wordpress_smtp_password (mail.smtp2go.com)
# - acf_pro_key (Advanced Custom Fields Pro)

# === Commands to edit vaults and deploy ===
# Edit production vault:
#   ansible-vault edit vars/production.enc
#
# Edit staging vault (optional, generate a fresh set by re-running this script):
#   ansible-vault edit vars/staging.enc
#
# Deploy to production (run full playbook; not all password tasks have tags: passwords):
#   ansible-playbook -i inventory.yaml librivox.yaml --ask-vault-pass --ask-become-pass
EOF
