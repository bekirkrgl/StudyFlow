using System.Text;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using StudyFlow.Api.Data;
using StudyFlow.Api.Models;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddAuthorization();
builder.Services.AddEndpointsApiExplorer();

builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "StudyFlow API",
        Version = "v1"
    });
    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Girişten alınan JWT token bilgisini girin."
    });
    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            Array.Empty<string>()
        }
    });
});

var connectionString = builder.Configuration
    .GetConnectionString("DefaultConnection")
    ?? throw new InvalidOperationException("DefaultConnection bulunamadı.");

builder.Services.AddDbContext<StudyFlowDbContext>(options =>
    options.UseSqlServer(connectionString));

builder.Services.AddScoped<IPasswordHasher<User>, PasswordHasher<User>>();

var jwtKey = builder.Configuration["Jwt:Key"]
    ?? throw new InvalidOperationException("Jwt:Key ayarı bulunamadı.");
if (Encoding.UTF8.GetByteCount(jwtKey) < 32)
    throw new InvalidOperationException("JWT anahtarı en az 32 byte olmalı.");

builder.Services
    .AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateLifetime = true,
            ValidateIssuerSigningKey = true,
            ValidIssuer = "StudyFlow.Api",
            ValidAudience = "StudyFlow.Mobile",
            IssuerSigningKey = new SymmetricSecurityKey(
                Encoding.UTF8.GetBytes(jwtKey)),
            ClockSkew = TimeSpan.FromMinutes(1)
        };
    });

var app = builder.Build();

// Başlangıç rolleri (mevcut migration'daki Roles tablosu).
using (var scope = app.Services.CreateScope())
{
    var db = scope.ServiceProvider.GetRequiredService<StudyFlowDbContext>();
    if (!await db.Roles.AnyAsync(r => r.Name == "Student"))
        db.Roles.Add(new Role { Name = "Student" });
    if (!await db.Roles.AnyAsync(r => r.Name == "Admin"))
        db.Roles.Add(new Role { Name = "Admin" });
    await db.SaveChangesAsync();

    // SADECE yerel Development ortamında, User Secrets ile demo admin oluştur.
    // Şifreyi koda yazma, GitHub'a koyma, videoda gösterme.
    if (app.Environment.IsDevelopment())
    {
        var email = builder.Configuration["DemoAdmin:Email"]?.Trim().ToLowerInvariant();
        var password = builder.Configuration["DemoAdmin:Password"];
        if (!string.IsNullOrWhiteSpace(email) &&
            !string.IsNullOrWhiteSpace(password) && password.Length >= 12 &&
            !await db.Users.AnyAsync(u => u.Email == email))
        {
            var adminRoleId = await db.Roles
                .Where(r => r.Name == "Admin")
                .Select(r => r.Id)
                .SingleAsync();
            var adminUser = new User
            {
                FullName = "StudyFlow Demo Admin",
                Email = email,
                RoleId = adminRoleId,
                CreatedAt = DateTime.UtcNow
            };
            var hasher = scope.ServiceProvider
                .GetRequiredService<IPasswordHasher<User>>();
            adminUser.PasswordHash = hasher.HashPassword(adminUser, password);
            db.Users.Add(adminUser);
            await db.SaveChangesAsync();
        }
    }
}

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}

// Android emülatörü için yerel HTTP kullanılıyor.
// Üretim ortamında HTTPS zorunlu olmalıdır.
app.UseHttpsRedirection();
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();
app.Run();
