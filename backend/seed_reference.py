from app.core.database import SessionLocal
from app.models import AdminRole, Connector, PaymentMethod

db = SessionLocal()
for role in ["super_admin", "admin", "moderator"]:
    if not db.query(AdminRole).filter_by(name=role).first():
        db.add(AdminRole(name=role))

for code, name in [("gbt", "GB/T"), ("ccs2", "CCS2"), ("type2", "Type 2"), ("chademo", "CHAdeMO")]:
    if not db.query(Connector).filter_by(code=code).first():
        db.add(Connector(code=code, display_name=name))

for code, name in [
    ("cash", "Cash"), ("uzcard", "Uzcard"), ("humo", "Humo"),
    ("visa", "Visa"), ("mastercard", "Mastercard"), ("click", "Click"),
    ("payme", "Payme"), ("uzum_bank", "Uzum Bank"), ("qr", "QR payment"),
    ("operator_app", "Operator app"), ("operator_wallet", "Operator wallet"),
]:
    if not db.query(PaymentMethod).filter_by(code=code).first():
        db.add(PaymentMethod(code=code, display_name=name))

db.commit()
db.close()
print("Reference data seeded successfully!")
