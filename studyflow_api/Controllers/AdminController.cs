using System.ComponentModel.DataAnnotations;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudyFlow.Api.Data;
using StudyFlow.Api.Models;

namespace StudyFlow.Api.Controllers;

[ApiController]
[Authorize(Roles = "Admin")]
[Route("api/admin")]
public class AdminController : ControllerBase
{
    private readonly StudyFlowDbContext _db;
    public AdminController(StudyFlowDbContext db) => _db = db;

    [HttpGet("users")]
    public async Task<IActionResult> UsersList()
    {
        var users = await _db.Users.AsNoTracking()
            .OrderBy(u => u.Id)
            .Select(u => new
            {
                u.Id, u.FullName, u.Email, Role = u.Role.Name, u.CreatedAt
            }).ToListAsync();
        return Ok(users);
    }

    [HttpPut("users/{id:int}/role")]
    public async Task<IActionResult> UpdateUserRole(int id, RoleInput input)
    {
        if (input.Role is not ("Student" or "Admin"))
            return BadRequest("Rol yalnızca Student veya Admin olabilir.");
        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == id);
        if (user == null) return NotFound();
        if (int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var me)
            && id == me && input.Role != "Admin")
            return BadRequest("Yönetici kendi yönetici yetkisini kaldıramaz.");
        var role = await _db.Roles.FirstOrDefaultAsync(r => r.Name == input.Role);
        if (role == null) return BadRequest("Rol bulunamadı.");
        user.RoleId = role.Id;
        await _db.SaveChangesAsync();
        return Ok(new { user.Id, Role = role.Name });
    }

    [HttpGet("categories")]
    public async Task<IActionResult> ListCategories()
    {
        var list = await _db.Categories.AsNoTracking()
            .OrderBy(c => c.Name)
            .Select(c => new { c.Id, c.Name, c.Description })
            .ToListAsync();
        return Ok(list);
    }

    [HttpPost("categories")]
    public async Task<IActionResult> CreateCategory(CategoryInput input)
    {
        var name = input.Name.Trim();
        if (string.IsNullOrWhiteSpace(name)) return BadRequest("Kategori adı gerekli.");
        if (await _db.Categories.AnyAsync(c => c.Name == name))
            return Conflict("Kategori zaten mevcut.");
        var category = new Category { Name = name, Description = input.Description?.Trim() };
        _db.Categories.Add(category);
        await _db.SaveChangesAsync();
        return Ok(new { category.Id, category.Name, category.Description });
    }

    [HttpPut("categories/{id:int}")]
    public async Task<IActionResult> UpdateCategory(int id, CategoryInput input)
    {
        var category = await _db.Categories.FirstOrDefaultAsync(c => c.Id == id);
        if (category == null) return NotFound();
        var name = input.Name.Trim();
        if (string.IsNullOrWhiteSpace(name)) return BadRequest("Kategori adı gerekli.");
        if (await _db.Categories.AnyAsync(c => c.Id != id && c.Name == name))
            return Conflict("Kategori zaten mevcut.");
        category.Name = name;
        category.Description = input.Description?.Trim();
        await _db.SaveChangesAsync();
        return Ok(new { category.Id, category.Name, category.Description });
    }

    [HttpDelete("categories/{id:int}")]
    public async Task<IActionResult> DeleteCategory(int id)
    {
        var category = await _db.Categories.FirstOrDefaultAsync(c => c.Id == id);
        if (category == null) return NotFound();
        if (await _db.Courses.AnyAsync(c => c.CategoryId == id))
            return Conflict("Bu kategoriyi kullanan dersler var.");
        _db.Categories.Remove(category);
        await _db.SaveChangesAsync();
        return NoContent();
    }
}

public class RoleInput
{
    [Required]
    public string Role { get; set; } = string.Empty;
}

public class CategoryInput
{
    [Required, MaxLength(100)]
    public string Name { get; set; } = string.Empty;
    [MaxLength(500)]
    public string? Description { get; set; }
}
