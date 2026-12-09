from app.core.database import SessionLocal
from app.core.security import hash_password
from app.models import AdminRole, AdminUser

db = SessionLocal()
role = db.query(AdminRole).filter_by(name="super_admin").first()
if not role:
    role = AdminRole(name="super_admin")
    db.add(role)
    db.flush()

admin = db.query(AdminUser).filter_by(email="admin@evtashkent.uz").first()
if admin:
    admin.password_hash = hash_password("Admin12345!")
else:
    db.add(AdminUser(email="admin@evtashkent.uz", password_hash=hash_password("Admin12345!"), full_name="Super Admin", role_id=role.id))
db.commit()
db.close()
print("READY! Login: admin@evtashkent.uz / Admin12345!")
