# 🌐 DNS CONFIGURATION GUIDE
## TerraFusion Market - terrafusionmarket.io

---

## 📋 Quick Setup Checklist

- [ ] Access domain registrar control panel
- [ ] Configure DNS records (A/CNAME)
- [ ] Set up SSL certificate
- [ ] Verify propagation
- [ ] Test production deployment

---

## 1️⃣ DOMAIN REGISTRAR CONFIGURATION

### Hostinger Configuration
```
1. Login to Hostinger Control Panel
2. Navigate to: Domains → terrafusionmarket.io → DNS/Nameservers
3. Choose: "Use Hostinger nameservers" or "Manage DNS records"
```

### GoDaddy Configuration
```
1. Login to GoDaddy Account
2. Navigate to: My Products → Domains → terrafusionmarket.io
3. Select: DNS → Manage Zones
```

### Namecheap Configuration
```
1. Login to Namecheap Dashboard
2. Navigate to: Domain List → terrafusionmarket.io
3. Click: Advanced DNS
```

---

## 2️⃣ DNS RECORDS CONFIGURATION

### Option A: Netlify Hosting (Recommended)

#### Primary Domain Setup
```
Type: CNAME
Name: @
Value: [your-site-name].netlify.app
TTL: 3600
```

#### WWW Subdomain
```
Type: CNAME
Name: www
Value: [your-site-name].netlify.app
TTL: 3600
```

### Option B: Traditional Hosting (IP Address)

#### Primary Domain Setup
```
Type: A
Name: @
Value: [YOUR-SERVER-IP]
TTL: 3600
```

#### WWW Subdomain
```
Type: CNAME
Name: www
Value: terrafusionmarket.io
TTL: 3600
```

### Option C: Cloudflare (CDN + Protection)

#### Step 1: Add Site to Cloudflare
```
1. Create Cloudflare account
2. Add site: terrafusionmarket.io
3. Update nameservers at registrar:
   - NS1: [cloudflare-ns1].ns.cloudflare.com
   - NS2: [cloudflare-ns2].ns.cloudflare.com
```

#### Step 2: Configure Records in Cloudflare
```
Type: A
Name: @
Value: [YOUR-SERVER-IP]
Proxy: Enabled (Orange Cloud)
TTL: Auto

Type: CNAME
Name: www
Value: terrafusionmarket.io
Proxy: Enabled (Orange Cloud)
TTL: Auto
```

---

## 3️⃣ SSL CERTIFICATE SETUP

### Automatic SSL (Netlify/Cloudflare)
```
✅ SSL automatically provisioned
✅ Auto-renewal enabled
✅ Force HTTPS redirect enabled
```

### Manual SSL (Let's Encrypt)
```bash
# Install certbot
sudo apt-get update
sudo apt-get install certbot

# Generate certificate
sudo certbot certonly --standalone -d terrafusionmarket.io -d www.terrafusionmarket.io

# Auto-renewal
sudo certbot renew --dry-run
```

### Hostinger SSL
```
1. Control Panel → Security → SSL
2. Select: Free SSL or Premium SSL
3. Domain: terrafusionmarket.io
4. Click: Install SSL
```

---

## 4️⃣ EMAIL CONFIGURATION (MX Records)

### Google Workspace
```
Priority | Type | Value
---------|------|------------------
1        | MX   | aspmx.l.google.com
5        | MX   | alt1.aspmx.l.google.com
5        | MX   | alt2.aspmx.l.google.com
10       | MX   | alt3.aspmx.l.google.com
10       | MX   | alt4.aspmx.l.google.com
```

### Microsoft 365
```
Priority | Type | Value
---------|------|------------------
0        | MX   | terrafusionmarket-io.mail.protection.outlook.com
```

### SPF Record (Email Authentication)
```
Type: TXT
Name: @
Value: "v=spf1 include:_spf.google.com ~all"
TTL: 3600
```

### DMARC Record (Email Security)
```
Type: TXT
Name: _dmarc
Value: "v=DMARC1; p=quarantine; rua=mailto:admin@terrafusionmarket.io"
TTL: 3600
```

---

## 5️⃣ SUBDOMAIN CONFIGURATION

### API Subdomain
```
Type: A
Name: api
Value: [API-SERVER-IP]
TTL: 3600
```

### Admin Dashboard
```
Type: CNAME
Name: admin
Value: admin-panel.netlify.app
TTL: 3600
```

### Development/Staging
```
Type: CNAME
Name: dev
Value: dev-terrafusion.netlify.app
TTL: 3600
```

---

## 6️⃣ VERIFICATION & TESTING

### DNS Propagation Check
```bash
# Check A record
nslookup terrafusionmarket.io

# Check CNAME
nslookup www.terrafusionmarket.io

# Check MX records
nslookup -query=mx terrafusionmarket.io

# Online tool
# Visit: https://dnschecker.org
# Enter: terrafusionmarket.io
```

### SSL Certificate Verification
```bash
# Check SSL certificate
openssl s_client -connect terrafusionmarket.io:443 -servername terrafusionmarket.io

# Online tool
# Visit: https://www.ssllabs.com/ssltest/
# Enter: terrafusionmarket.io
```

### Website Availability
```bash
# Check HTTP response
curl -I https://terrafusionmarket.io

# Check redirect
curl -I http://terrafusionmarket.io
```

---

## 7️⃣ COMMON DNS PROVIDERS

### Netlify DNS Settings
```
1. Dashboard → Sites → terrafusion-site
2. Domain settings → Add custom domain
3. Enter: terrafusionmarket.io
4. Follow verification steps
5. SSL auto-provisioned
```

### Vercel DNS Settings
```
1. Dashboard → Project → Settings → Domains
2. Add domain: terrafusionmarket.io
3. Configure records as shown
4. SSL auto-enabled
```

### AWS Route 53
```
1. Create Hosted Zone: terrafusionmarket.io
2. Note the 4 nameservers
3. Update at registrar
4. Add A/CNAME records
```

---

## 8️⃣ TROUBLESHOOTING

### Issue: DNS Not Propagating
```
Solution:
- Wait 24-48 hours for full propagation
- Clear local DNS cache:
  Windows: ipconfig /flushdns
  Mac: sudo dscacheutil -flushcache
  Linux: sudo systemd-resolve --flush-caches
```

### Issue: SSL Certificate Error
```
Solution:
- Ensure DNS fully propagated
- Verify domain ownership
- Re-provision certificate
- Check CAA records if present
```

### Issue: www not working
```
Solution:
- Add CNAME record for www
- Ensure both @ and www configured
- Set up redirect rules
```

### Issue: Email not working
```
Solution:
- Verify MX records priority
- Check SPF/DKIM/DMARC records
- Test with mail-tester.com
```

---

## 9️⃣ PRODUCTION DEPLOYMENT COMMANDS

### After DNS Configuration
```bash
# Deploy to Netlify
npx netlify deploy --dir=final-deploy --prod

# Verify deployment
curl -I https://terrafusionmarket.io

# Monitor
./CONTINUOUS_MONITORING.sh
```

---

## 🔐 SECURITY BEST PRACTICES

1. **Enable DNSSEC** if supported by registrar
2. **Use CAA records** to restrict certificate authorities
3. **Configure rate limiting** in Cloudflare/CDN
4. **Enable HSTS** headers for force HTTPS
5. **Regular monitoring** of DNS changes

---

## 📞 SUPPORT CONTACTS

- **Hostinger Support**: support.hostinger.com
- **Netlify Support**: answers.netlify.com
- **Cloudflare Support**: support.cloudflare.com
- **Domain Registrar**: Check account dashboard

---

## ✅ FINAL CHECKLIST

- [ ] DNS records configured
- [ ] SSL certificate active
- [ ] Email records set (if needed)
- [ ] Propagation verified
- [ ] HTTPS redirect working
- [ ] WWW redirect configured
- [ ] Monitoring enabled
- [ ] Backup DNS documented

---

**Last Updated**: January 11, 2025  
**Domain**: terrafusionmarket.io  
**Brand**: Infrastructure Intelligence, Infinite Scale